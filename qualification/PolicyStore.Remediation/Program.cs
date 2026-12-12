using System.Text.Json;
using CedarEngine = CedarSharp.CedarEngine;
using DogwoodSharp;
using DogwoodSharp.Experimental.CedarSharp;

var cases = new List<string>();
void Require(bool condition, string name)
{
    if (!condition)
        throw new InvalidOperationException(name);
    cases.Add(name);
}

const string schema = """
    namespace App {
        entity User in [Group] { name: String };
        entity Group;
        entity Doc;
        action read appliesTo { principal: [User], resource: [Doc] };
    }
    """;
const string permit = """
    permit(principal, action == App::Action::"read", resource)
      when { principal in App::Group::"admins" };
    """;

var cedar = new CedarEngine().GetVersion();
var dogwood = Dogwood.GetNativeVersion();
using var plan = DogwoodCedarAuthorizer.ForLoweredBundle(permit, new DogwoodSchema(schema));

CedarAuthorizationInput Request(string action, string parent, string context = "{}")
{
    var entities = JsonSerializer.Serialize(new[]
    {
        new
        {
            uid = new { type = "App::User", id = "alice" },
            attrs = new { name = "Alice" },
            parents = new[] { new { type = "App::" + parent, id = "admins" } }
        }
    });
    return new(new("App::User", "alice"), new("App::Action", action), new("App::Doc", "d1"), context, entities);
}

var allow = plan.Authorize(Request("read", "Group"));
Require(allow.Authorized && allow.IsCleanAllow && allow.Decision == CedarDecision.Allow, "valid parent grants");
var wrongParent = plan.Authorize(Request("read", "Doc"));
Require(wrongParent.OperationFailed && wrongParent.Decision is null && !wrongParent.Authorized &&
    wrongParent.Errors.Any(error => error.Category == CedarDiagnosticCategory.EntityConformance),
    "wrong parent is invalid request");
var unknown = plan.Authorize(Request("delete", "Group"));
Require(unknown.OperationFailed && unknown.Decision is null && !unknown.Authorized &&
    unknown.Stage == CedarAuthorizationStage.SchemaOrRequestValidation &&
    unknown.Errors.Single().Category == CedarDiagnosticCategory.UndeclaredAction,
    "undeclared action has a request diagnostic");
var malformed = plan.Authorize(Request("read", "Group", "{"));
Require(malformed.OperationFailed && malformed.Stage == CedarAuthorizationStage.RequestConstruction &&
    !malformed.Authorized && malformed.Decision is null, "malformed request is refused");

try
{
    var impossible = schema.Replace("User in [Group]", "User", StringComparison.Ordinal);
    using var invalid = DogwoodCedarAuthorizer.ForLoweredBundle(permit, new DogwoodSchema(impossible));
    throw new InvalidOperationException("Impossible bundle was constructed");
}
catch (CedarBundleException error)
{
    Require(error.Failure == CedarBundleFailure.LoweringNotExported &&
        error.Validation is { Parsed: true, Lowered: true, IsValid: false } validation &&
        validation.ValidationErrors.Any(finding => finding.Category == PolicyValidationCategory.Cedar),
        "construction exposes upstream validation");
}

const string temporalSchema = """
    namespace Cyc {
        entity A in [B]; entity B in [A]; entity Doc;
        action read appliesTo { principal: [A], resource: [Doc],
            context: { input: { stock: String }, count: Long, flag: Bool } };
        action approve appliesTo { principal: [A], resource: [Doc],
            context: { input: { stock: String }, count: Long, flag: Bool } };
    }
    """;
const string temporal = """
    permit(principal, action == Cyc::Action::"read", resource)
        when temporal { formerly within 1h Cyc::Action::"approve"::request { input.stock: context.input.stock } };
    """;
using var trusted = DogwoodCedarAuthorizer.ForLoweredBundle(temporal, new DogwoodSchema(temporalSchema));
var principal = new CedarEntityRef("Cyc::A", "a1");
var resource = new CedarEntityRef("Cyc::Doc", "d1");
const string complete = """{"input":{"stock":"AMZN"},"count":5,"flag":true}""";
var request = new CedarAuthorizationInput(principal, new("Cyc::Action", "read"), resource, complete, "[]");
DogwoodTrustedRuntime Runtime(string context, long time) => new(100, string.Empty,
    [new("historic", time, "Cyc::Action", "approve", "request", principal, resource, context, context, "[]")], []);
var hit = trusted.AuthorizeWithTrustedRuntime(request, Runtime(complete, 0));
Require(hit.Authorized && hit.IsCleanAllow, "complete trusted history grants within the window");
var outside = trusted.AuthorizeWithTrustedRuntime(request, Runtime(complete, -7100));
Require(outside.Decision == CedarDecision.Deny && !outside.OperationFailed && !outside.Authorized,
    "complete trusted history outside the window denies");
var incomplete = trusted.AuthorizeWithTrustedRuntime(request, Runtime("""{"input":{"stock":"AMZN"}}""", 0));
Require(incomplete.OperationFailed && !incomplete.Authorized && incomplete.Decision is null &&
    incomplete.Stage == CedarAuthorizationStage.TrustedBindingUnavailable,
    "incomplete trusted history fails closed");
Require(!trusted.Authorize(request).Authorized, "ordinary caller cannot supply trusted evaluation");

Console.WriteLine(JsonSerializer.Serialize(new { Cedar = cedar, Dogwood = dogwood, Cases = cases }));
