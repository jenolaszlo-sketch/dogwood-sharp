using DogwoodSharp.Experimental.CedarSharp;
using Xunit;

namespace DogwoodSharp.CedarSharp.Tests;

public sealed class RemediationContractTests
{
    private const string CyclicSchema = """
        namespace Cyc {
          entity A in [B];
          entity B in [C];
          entity C in [D];
          entity D in [A];
          entity Doc { owner: A, status: String };
          action "read" appliesTo { principal: [A], resource: [Doc], context: { input: { stock: String }, count: Long, flag: Bool } };
          action "approve" appliesTo { principal: [A], resource: [Doc], context: { input: { stock: String }, count: Long, flag: Bool } };
        }
        """;

    private const string TemporalPolicy = """
        permit (principal, action == Cyc::Action::"read", resource)
        when temporal { formerly within 1h Cyc::Action::"approve"::request { input.stock: context.input.stock } };
        """;

    [Fact]
    public void OriginalIncompleteTrustedHistoryFailsClosed()
    {
        using var plan = DogwoodCedarAuthorizer.ForLoweredBundle(TemporalPolicy, new DogwoodSchema(CyclicSchema));
        var result = AuthorizeHistory(plan, """{"input":{"stock":"AMZN"}}""", 0, "approve");

        Assert.False(result.Authorized);
        Assert.False(result.IsCleanAllow);
        Assert.True(result.OperationFailed);
        Assert.Null(result.Decision);
        Assert.Equal(CedarAuthorizationStage.TrustedBindingUnavailable, result.Stage);
        var diagnostic = Assert.Single(result.Errors);
        Assert.Equal(CedarDiagnosticCategory.TrustedBindingUnavailable, diagnostic.Category);
        Assert.Contains("history-1", diagnostic.Message, StringComparison.Ordinal);
        Assert.Contains("count", diagnostic.Message, StringComparison.Ordinal);
    }

    [Theory]
    [InlineData("AMZN", 0, "approve", CedarDecision.Allow)]
    [InlineData("AMZN", -7100, "approve", CedarDecision.Deny)]
    [InlineData("AMZN", 0, "read", CedarDecision.Deny)]
    [InlineData("MSFT", 0, "approve", CedarDecision.Deny)]
    public void CompleteTrustedHistoryUsesTheDeclaredActionWindowAndStock(
        string stock, long timestamp, string action, CedarDecision expected)
    {
        using var plan = DogwoodCedarAuthorizer.ForLoweredBundle(TemporalPolicy, new DogwoodSchema(CyclicSchema));
        var context = System.Text.Json.JsonSerializer.Serialize(new { input = new { stock }, count = 5, flag = true });
        var result = AuthorizeHistory(plan, context, timestamp, action);

        Assert.False(plan.SelfContained);
        Assert.False(result.OperationFailed);
        Assert.Equal(CedarAuthorizationStage.Evaluation, result.Stage);
        Assert.Equal(expected, result.Decision);
        Assert.Equal(expected == CedarDecision.Allow, result.IsCleanAllow);
        Assert.Equal(expected == CedarDecision.Allow, result.Authorized);
        Assert.Empty(result.Errors);
        Assert.Empty(result.PolicyErrors);
    }

    private static CedarAuthorizationResult AuthorizeHistory(
        DogwoodCedarAuthorizer plan, string context, long timestamp, string action)
    {
        var principal = new CedarEntityRef("Cyc::A", "a1");
        var resource = new CedarEntityRef("Cyc::Doc", "doc1");
        var current = new CedarAuthorizationInput(principal, new CedarEntityRef("Cyc::Action", "read"), resource,
            """{"input":{"stock":"AMZN"},"count":5,"flag":true}""", "[]");
        var history = new DogwoodTrustedEvent("history-1", timestamp, "Cyc::Action", action, "request",
            principal, resource, context, context, "[]");
        return plan.AuthorizeWithTrustedRuntime(current, new DogwoodTrustedRuntime(100, string.Empty, [history], []));
    }

    private const string InvalidMembershipSchema = """
        namespace App {
            entity User { name: String };
            entity Group;
            entity Doc { owner: User, secret?: Bool };
            action read appliesTo { principal: [User], resource: [Doc] };
        }
        """;

    private const string MembershipPolicy = """
        permit(principal, action == App::Action::"read", resource)
            when { principal in App::Group::"admins" };
        """;

    [Fact]
    public void ImpossibleMembershipReportsDogwoodConstructionValidation()
    {
        var error = Assert.Throws<CedarBundleException>(() =>
            DogwoodCedarAuthorizer.ForLoweredBundle(MembershipPolicy, new DogwoodSchema(InvalidMembershipSchema)));

        Assert.Equal(CedarBundleFailure.LoweringNotExported, error.Failure);
        Assert.NotNull(error.Validation);
        Assert.True(error.Validation.Parsed);
        Assert.True(error.Validation.Lowered);
        Assert.False(error.Validation.IsValid);
        Assert.Contains(error.Validation.ValidationErrors, finding => finding.Category == PolicyValidationCategory.Cedar);
    }

    [Theory]
    [InlineData("Group", true)]
    [InlineData("Doc", false)]
    public void DeclaredMembershipDistinguishesRealParentFromWrongEntityType(string parentType, bool authorized)
    {
        const string schema = """
            namespace App {
                entity User in [Group] { name: String };
                entity Group;
                entity Doc;
                action read appliesTo { principal: [User], resource: [Doc] };
            }
            """;
        using var plan = DogwoodCedarAuthorizer.ForLoweredBundle(MembershipPolicy, new DogwoodSchema(schema));
        var entities = System.Text.Json.JsonSerializer.Serialize(new[]
        {
            new
            {
                uid = new { type = "App::User", id = "alice" },
                attrs = new { name = "Alice" },
                parents = new[] { new { type = $"App::{parentType}", id = "admins" } }
            }
        });
        var input = new CedarAuthorizationInput(new("App::User", "alice"), new("App::Action", "read"),
            new("App::Doc", "d1"), "{}", entities);
        var result = plan.Authorize(input);

        Assert.Equal(authorized, result.Authorized);
        Assert.Equal(authorized, result.IsCleanAllow);
        if (authorized)
        {
            Assert.Equal(CedarDecision.Allow, result.Decision);
            Assert.Empty(result.Errors);
        }
        else
        {
            Assert.True(result.OperationFailed);
            Assert.Null(result.Decision);
            Assert.Equal(CedarAuthorizationStage.SchemaOrRequestValidation, result.Stage);
            Assert.Contains(result.Errors, diagnostic => diagnostic.Category == CedarDiagnosticCategory.EntityConformance);
        }
    }


    [Theory]
    [InlineData("action `App::Action::\"read\"` is not defined in the supplied schema", CedarDiagnosticCategory.UndeclaredAction)]
    [InlineData("action `App::Action::\"read\"` is unavailable", CedarDiagnosticCategory.OperationError)]
    [InlineData("entity `App::User::\"alice\"` is not defined in the supplied schema", CedarDiagnosticCategory.OperationError)]
    [InlineData("unknown native failure", CedarDiagnosticCategory.OperationError)]
    [InlineData("entity does not exist", CedarDiagnosticCategory.MissingEntity)]
    public void DiagnosticClassificationRequiresTheCompleteUndeclaredActionShape(
        string message, CedarDiagnosticCategory expected)
    {
        // Direct classifier coverage lets the negative controls isolate each half of the native message.
        var classify = typeof(DogwoodCedarAuthorizer).GetMethod("Classify",
            System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Static);
        Assert.NotNull(classify);
        Assert.Equal(expected, Assert.IsType<CedarDiagnosticCategory>(classify.Invoke(null, [message])));
    }

    [Fact]
    public void TrustedProviderFactoriesRejectNullAtThePublicBoundary()
    {
        Assert.Throws<ArgumentNullException>("name", () => DogwoodTrustedProviderOutcome.Succeeded(null!, "true"));
        Assert.Throws<ArgumentNullException>("valueJson", () => DogwoodTrustedProviderOutcome.Succeeded("App::Provider", null!));
        Assert.Throws<ArgumentNullException>("name", () => DogwoodTrustedProviderOutcome.Omitted(null!));
        Assert.Throws<ArgumentNullException>("name", () => DogwoodTrustedProviderOutcome.Failed(null!, "Failure"));
        Assert.Throws<ArgumentNullException>("message", () => DogwoodTrustedProviderOutcome.Failed("App::Provider", null!));
    }
}
