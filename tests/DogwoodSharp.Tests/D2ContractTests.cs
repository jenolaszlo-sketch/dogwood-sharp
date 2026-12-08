using System.Text.Json;
using System.Text.Json.Nodes;
using Xunit;

namespace DogwoodSharp.Tests;

public sealed class D2ContractTests
{
    private const string Read = """action == App::Action::"read" """;
    private const string Group = """action in App::Action::"group" """;
    private const string Event = """when temporal { formerly within 1h App::Action::"read"::request { input.count: 3 } }""";
    private const string Field = "policy_0__temporal_0";
    private const string ValidSchema = """
        namespace App {
          entity User;
          entity Doc;
          action "read" appliesTo {
            principal: [User], resource: [Doc], context: { input: { count: Long } }
          };
        }
        """;

    // G3-ALIGN-02 / ECR-04: dogwood-language 1.2.1 @ 0fd0c6c7 rejects a declared
    // context attribute whose name lowering reserves for a temporal leaf at
    // schema-augmentation time (upstream: dogwood-lean/Dogwood/Frontend/Augment.lean
    // line 182, "a name lowering reserves for the value of a temporal leaf"), i.e.
    // earlier and stricter than the collision-check stage the frozen expectations
    // targeted. The security intent is unchanged: a reserved generated name can
    // never be shadowed by a declared attribute. The original collision-stage
    // expectations are preserved in the branch history and in
    // research/POLICY-STORE-G3-ALIGN-02/D-A203.
    [Theory]
    [InlineData("policy_0__temporal_0: String", null, Field)]
    [InlineData("policy_0__temporal_0: Bool", null, Field)]
    [InlineData("policy_0__temporal_0?: Bool", null, Field)]
    [InlineData("policy_0__temporal_0: Undefined", null, Field)]
    [InlineData("custom_0__temporal_0: Bool", "custom", "custom_0__temporal_0")]
    public void ExplicitScopeRejectsDeclaredGeneratedFields(string declaration, string? distincter, string field)
    {
        var schema = new DogwoodSchema(
            ValidSchema.Replace("count: Long } }", $"count: Long }}, {declaration} }}", StringComparison.Ordinal),
            Distincter: distincter);
        AssertReservedNameRejected(Temporal(Read), schema, field);
    }

    [Fact]
    public void ResolvesSharedContextAliasesInTheirDeclaringNamespace()
    {
        var actionSchema = ValidSchema
            .Replace("context: { input: { count: Long } }", "context: Common::Alias", StringComparison.Ordinal);
        var schema = new DogwoodSchema("\uFEFF" + """
            namespace Common {
              type Shared = { input: { count: Long }, policy_0__temporal_0: Bool };
              type Alias = Shared;
            }
            """ + "\n" + actionSchema);

        AssertReservedNameRejected(Temporal(Read), schema, Field);
    }

    [Theory]
    [InlineData(Group)]
    [InlineData("action")]
    [InlineData("""action in [App::Action::"read", App::Action::"write"] """)]
    public void ChecksEveryAffectedConcreteAction(string scope)
    {
        var schema = new DogwoodSchema(Actions(writeDeclaration: ", policy_0__temporal_0: Bool"));
        AssertReservedNameRejected(Temporal(scope), schema, Field);
    }

    [Fact]
    public void RepeatedCallsReportTheSameFirstCollisionAcrossAffectedActions()
    {
        var text = Actions(", policy_0__temporal_0: Bool")
            .Replace("count: Long } }", "count: Long }, policy_0__temporal_0: Bool }", StringComparison.Ordinal);
        var schema = new DogwoodSchema(text);
        for (int index = 0; index < 3; index++)
        {
            AssertReservedNameRejected(Temporal(Group), schema, Field);
        }
    }

    [Theory]
    [InlineData("policy_1__temporal_0", false)]
    [InlineData("policy_0__temporal_1", true)]
    public void ChecksEveryGeneratedField(string field, bool sameRule)
    {
        string source = sameRule
            ? $"permit (principal, {Read}, resource) {Event} {Event};"
            : $"{Temporal(Read)}\n{Temporal(Read)}";
        var schema = new DogwoodSchema(ValidSchema.Replace("count: Long } }",
            $"count: Long }}, {field}: Bool }}", StringComparison.Ordinal));
        AssertReservedNameRejected(source, schema, field);
    }

    [Fact]
    public void ValidTemporalExportAcceptsSimilarNamesButRejectsReservedOnes()
    {
        string source = Temporal(Read);
        // A similar but non-reserved name (custom_0__temporal_99) is still accepted.
        var allowed = new DogwoodSchema(
            Actions("").Replace("count: Long } }", "count: Long }, custom_0__temporal_99: Bool }", StringComparison.Ordinal),
            Distincter: "custom");
        var result = Dogwood.Lower(source, allowed);
        Assert.True(result.ArtifactsExported, Describe(result));
        Assert.False(result.SelfContainedCedar);
        Assert.Contains("context.custom_0__temporal_0", result.CedarPolicyText, StringComparison.Ordinal);
        Assert.Contains("custom_0__temporal_99", result.CedarSchemaText, StringComparison.Ordinal);
        Assert.Equal("custom_0", Assert.Single(result.Rules).CedarPolicyId);
        Assert.Equal("custom_0", Assert.Single(Dogwood.Validate(source, allowed).Rules).CedarPolicyId);

        // G3-ALIGN-02 / ECR-04: a reserved generated name is now rejected at
        // augmentation even on an action the temporal rule does not target.
        var reserved = new DogwoodSchema(Actions(", custom_0__temporal_0: Bool"), Distincter: "custom");
        AssertReservedNameRejected(source, reserved, "custom_0__temporal_0");
    }

    [Fact]
    public void ActionSchemaConstructionFailurePrecedesLowering()
    {
        string deep = new string('<', 100);
        var result = Dogwood.Lower("permit(principal, action, resource);", new DogwoodSchema(deep));
        Assert.True(result.Validation.ServiceSchemaBuilt);
        Assert.True(result.Parsed);
        Assert.False(result.Validation.ActionSchemaBuilt);
        Assert.False(result.Lowered);
        Assert.Equal(DogwoodStage.ActionSchema, result.StageError?.Stage);
        AssertEmptyExport(result);
    }

    [Fact]
    public void ImpossiblePolicyIsAnErrorNotAWarning()
    {
        // G3-ALIGN-02 / ECR-04: dogwood-language 1.2.1 @ 0fd0c6c7 promotes Cedar's
        // ImpossiblePolicy warning to an error (upstream:
        // dogwood-language/src/validate.rs lines 216-238: "an impossible policy
        // ... never applies, and a `forbid` written that way protects nothing").
        // The original warning-only expectation is preserved in the branch history
        // and in research/POLICY-STORE-G3-ALIGN-02/D-A203.
        const string source = "permit(principal, action, resource) when { false };";
        var result = Dogwood.Lower(source, new DogwoodSchema(ValidSchema));
        // Lowering itself succeeds; the promoted error is a validation finding,
        // which blocks the artifact export (bridge d2.rs: validation runs before
        // export and returns early on failure; IsLowered mirrors the export).
        Assert.True(result.Lowered, Describe(result));
        Assert.False(result.ArtifactsExported);
        Assert.Null(result.StageError);
        var error = Assert.Single(result.Validation.ValidationErrors);
        Assert.Contains("policy is impossible", error.Message, StringComparison.Ordinal);
        Assert.Empty(result.Validation.ValidationWarnings);
        Assert.Empty(result.Rules);
    }

    [Fact]
    public void FailureWithDistincterPreservesExactFindingsAndSuppressesExport()
    {
        var schema = new DogwoodSchema(ValidSchema, Distincter: "batch");
        const string source = "permit(principal, action, resource) when { context.unknown > 3 };";
        var validated = Dogwood.Validate(source, schema);
        var result = Dogwood.Lower(source, schema);
        Assert.True(result.Lowered);
        Assert.True(result.Validation.CollisionCheckPassed);
        Assert.False(result.Validation.IsValid);
        Assert.NotEmpty(result.Validation.ValidationErrors);
        Assert.Equal(validated.ValidationErrors.AsEnumerable(), result.Validation.ValidationErrors.AsEnumerable());
        AssertEmptyExport(result);
    }

    [Fact]
    public async Task IndependentConcurrentCallsKeepImmutableSnapshots()
    {
        string source = Temporal(Read);
        var colliding = new DogwoodSchema(ValidSchema.Replace("count: Long } }",
            "count: Long }, policy_0__temporal_0: Bool }", StringComparison.Ordinal));
        var failed = Dogwood.Lower(source, colliding);
        AssertEmptyExport(failed);
        // G3-ALIGN-02 / ECR-04: the reserved name is rejected at augmentation
        // (see AssertReservedNameRejected), so there is no collision-check result.
        Assert.Contains("reserves for the value of a temporal leaf", failed.StageError?.Message ?? "", StringComparison.Ordinal);
        Assert.Null(failed.Validation.Collision);
        var success = Dogwood.Lower(source, new DogwoodSchema(ValidSchema));
        Assert.True(success.ArtifactsExported, Describe(success));
        var altered = success.Rules.SetItem(0, success.Rules[0] with { CedarPolicyId = "other" });
        Assert.NotEqual(altered[0], success.Rules[0]);
        var results = await Task.WhenAll(Enumerable.Range(0, 12).Select(index => Task.Run(() =>
            Dogwood.Lower(source, index % 2 == 0 ? colliding :
                new DogwoodSchema(ValidSchema, Distincter: $"batch_{index}")))));

        for (int index = 0; index < results.Length; index++)
        {
            if (index % 2 == 0)
            {
                Assert.Equal(failed.StageError?.Message, results[index].StageError?.Message);
                AssertEmptyExport(results[index]);
            }
            else
            {
                Assert.True(results[index].ArtifactsExported, Describe(results[index]));
                Assert.Equal($"batch_{index}_0", Assert.Single(results[index].Rules).CedarPolicyId);
            }
        }

        Assert.Equal("policy_0", Assert.Single(success.Rules).CedarPolicyId);
    }

    [Theory]
    [InlineData("parsed", "\"true\"")]
    [InlineData("lowered", "false")]
    [InlineData("actionSchemaBuilt", "false")]
    [InlineData("collisionCheckPassed", "false")]
    [InlineData("validationPassed", "false")]
    [InlineData("artifactsExported", "false")]
    [InlineData("ruleCount", "-1")]
    [InlineData("rules", "[]")]
    [InlineData("cedarPolicyText", "null")]
    [InlineData("cedarSchemaJson", "\"[]\"")]
    [InlineData("cedarSchemaJson", "null")]
    [InlineData("cedarSchemaText", "null")]
    [InlineData("cedarSchemaText", "\"\"")]
    [InlineData("cedarSchemaText", "\" \\t\\n\"")]
    [InlineData("validationErrors", """[{"category":"cedar","message":"error","location":null}]""")]
    [InlineData("collision", """{"field":"f","actionNamespace":null,"actionId":"read"}""")]
    public void RejectsContradictoryNativeReplies(string property, string replacement)
    {
        var reply = JsonNode.Parse("""
            {"serviceSchemaBuilt":true,"parsed":true,"policyCount":1,"parseDiagnostics":[],
             "actionSchemaBuilt":true,"lowered":true,"ruleCount":1,"selfContainedCedar":true,
             "collisionCheckPassed":true,"collision":null,"validationPassed":true,
             "validationErrors":[],"validationWarnings":[],"artifactsExported":true,"stageError":null,
             "rules":[{"ruleIndex":0,"cedarPolicyId":"policy_0","sourceText":"permit(principal,action,resource);"}],
             "cedarPolicyText":"permit(principal,action,resource);",
             "cedarSchemaJson":"{\"App\":{\"entityTypes\":{},\"actions\":{}}}",
             "cedarSchemaText":"namespace App {\n}\n"}
            """)!.AsObject();
        using (var positive = JsonDocument.Parse(reply.ToJsonString()))
        {
            Assert.True(NativeBridge.ReadLoweredResult(positive.RootElement, 40).ArtifactsExported);
        }

        reply[property] = JsonNode.Parse(replacement);
        using var malformed = JsonDocument.Parse(reply.ToJsonString());
        var exception = Assert.Throws<DogwoodBridgeException>(() =>
            NativeBridge.ReadLoweredResult(malformed.RootElement, 40));
        Assert.Equal(DogwoodBridgeFailure.MalformedResponse, exception.Failure);
    }

    [Theory]
    [InlineData("", false)]
    [InlineData("entity User;", true)]
    [InlineData("namespace Empty {}", true)]
    [InlineData("namespace App { entity User; }", true)]
    [InlineData("type Shared = String;", true)]
    public void ExportsBothSchemaFormsWithNoPolicies(string schema, bool hasText)
    {
        var lowered = Dogwood.Lower("", new DogwoodSchema(schema));

        Assert.True(lowered.ArtifactsExported, Describe(lowered));
        Assert.True(lowered.IsLowered);
        Assert.Empty(lowered.CedarPolicyText);
        Assert.Empty(lowered.Rules);
        Assert.Equal(hasText, !string.IsNullOrWhiteSpace(lowered.CedarSchemaText));
        using var schemaJson = JsonDocument.Parse(lowered.CedarSchemaJson);
        Assert.Equal(hasText, schemaJson.RootElement.EnumerateObject().MoveNext());
    }

    [Theory]
    [InlineData("{}", "", true)]
    [InlineData("""{"":{"entityTypes":{},"actions":{}}}""", "", true)]
    [InlineData("{}", "entity Phantom;", false)]
    [InlineData("{}", " \t\n", false)]
    [InlineData("""{"":{"entityTypes":{},"actions":{}}}""", "entity Phantom;", false)]
    [InlineData("""{"App":{"entityTypes":{},"actions":{}}}""", "", false)]
    [InlineData("""{"":{"entityTypes":{"User":{}},"actions":{}}}""", "", false)]
    [InlineData("""{"":{"entityTypes":{},"actions":{"read":{}}}}""", "", false)]
    [InlineData("""{"":{"entityTypes":{},"actions":{},"commonTypes":{"T":{"type":"String"}}}}""", "", false)]
    [InlineData("""{"App":{"entityTypes":{},"actions":{}}}""", "  \n", false)]
    [InlineData("""{"App":null}""", "namespace App {}", false)]
    [InlineData("""{"App":{"entityTypes":[],"actions":{}}}""", "namespace App {}", false)]
    [InlineData("{", "", false)]
    public void ChecksSchemaCompletenessIndependentlyOfRuleCount(string schemaJson, string schemaText, bool complete)
    {
        var reply = JsonNode.Parse("""
            {"serviceSchemaBuilt":true,"parsed":true,"policyCount":0,"parseDiagnostics":[],
             "actionSchemaBuilt":true,"lowered":true,"ruleCount":0,"selfContainedCedar":true,
             "collisionCheckPassed":true,"collision":null,"validationPassed":true,
             "validationErrors":[],"validationWarnings":[],"artifactsExported":true,"stageError":null,
             "rules":[],"cedarPolicyText":""}
            """)!.AsObject();
        reply["cedarSchemaJson"] = schemaJson;
        reply["cedarSchemaText"] = schemaText;
        using var document = JsonDocument.Parse(reply.ToJsonString());
        if (complete)
        {
            Assert.True(NativeBridge.ReadLoweredResult(document.RootElement, 0).IsLowered);
        }
        else
        {
            var exception = Assert.Throws<DogwoodBridgeException>(() =>
                NativeBridge.ReadLoweredResult(document.RootElement, 0));
            Assert.Equal(DogwoodBridgeFailure.MalformedResponse, exception.Failure);
        }
    }

    private static string Temporal(string action) => $"permit (principal, {action}, resource) {Event};";

    private static string Actions(string writeDeclaration)
    {
        string schema = ValidSchema.Replace("action \"read\" appliesTo",
            "action \"group\"; action \"nested\" in [\"group\"]; action \"read\" in [\"nested\"] appliesTo",
            StringComparison.Ordinal);
        return schema.Insert(schema.LastIndexOf('}'), $$"""
            action "write" in ["nested"] appliesTo {
              principal: [User], resource: [Doc], context: { input: { count: Long }{{writeDeclaration}} }
            };
            """);
    }

    /// <summary>
    /// Asserts the G3-ALIGN-02 aligned behaviour: declaring a context attribute
    /// whose name lowering reserves for a temporal leaf is rejected while the
    /// policy set is lowered against the augmented action schema (dogwood 1.2.1
    /// @ 0fd0c6c7, Augment.lean:182; probe-verified on the aligned bridge: stage
    /// "lower", category "policy", message "schema augmentation failed: ...").
    /// Fails closed: the action schema is built (parsing succeeded) but nothing
    /// is lowered, validated or exported.
    /// </summary>
    private static void AssertReservedNameRejected(string source, DogwoodSchema schema, string field)
    {
        var lowered = Dogwood.Lower(source, schema);
        AssertEmptyExport(lowered);
        foreach (var result in new[] { lowered.Validation, Dogwood.Validate(source, schema) })
        {
            Assert.True(result.ActionSchemaBuilt);
            Assert.False(result.Lowered);
            Assert.Equal(DogwoodStage.Lower, result.StageError?.Stage);
            Assert.Equal(DogwoodFailureCategory.Policy, result.StageError?.Category);
            Assert.Contains(field, result.StageError?.Message ?? "", StringComparison.Ordinal);
            Assert.Contains("reserves for the value of a temporal leaf", result.StageError?.Message ?? "", StringComparison.Ordinal);
            Assert.False(result.ValidationPassed);
            Assert.Null(result.Collision);
            Assert.Empty(result.Rules);
            Assert.Empty(result.ValidationErrors);
        }
    }

    private static string Describe(DogwoodLoweredPolicySet result) => result.StageError?.Message ??
        string.Join("\n", result.Validation.ValidationErrors.Select(finding => finding.Message));

    private static void AssertEmptyExport(DogwoodLoweredPolicySet result)
    {
        Assert.False(result.ArtifactsExported);
        Assert.False(result.IsLowered);
        Assert.Empty(result.CedarPolicyText);
        Assert.Empty(result.CedarSchemaJson);
        Assert.Empty(result.CedarSchemaText);
        Assert.Empty(result.Rules);
    }
}
