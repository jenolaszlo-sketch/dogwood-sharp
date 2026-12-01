using System.Runtime.InteropServices;
using System.Text;

// Native (win-x64) baseline for the same bridge calls, used to compare with the
// browser/WASM results. Loads the pinned, hash-verified staging binaries from the
// canonical repositories.

unsafe
{
var cedar = NativeLibrary.Load(@"C:\Users\Laszlos\source\repos\CedarSharp\native\staging\win-x64\native\cedarsharp_native.dll");
var dogwood = NativeLibrary.Load(@"D:\projects\dogwood-sharp\artifacts\aot\win-x64\net10.0\runtimes\win-x64\native\dogwoodsharp_bridge.dll");

var cedarAbi = (delegate* unmanaged[Cdecl]<uint>)NativeLibrary.GetExport(cedar, "cedarsharp_abi_version");
var cedarCall = (delegate* unmanaged[Cdecl]<uint, byte*, nuint, Buffer*, uint>)NativeLibrary.GetExport(cedar, "cedarsharp_call_v1");
var cedarFree = (delegate* unmanaged[Cdecl]<Buffer, void>)NativeLibrary.GetExport(cedar, "cedarsharp_free_v1");

var dogwoodAbi = (delegate* unmanaged[Cdecl]<uint>)NativeLibrary.GetExport(dogwood, "dogwoodsharp_abi_version");
var dogwoodCall = (delegate* unmanaged[Cdecl]<uint, uint, byte*, uint, Buffer*, uint>)NativeLibrary.GetExport(dogwood, "dogwoodsharp_call_v1");
var dogwoodFree = (delegate* unmanaged[Cdecl]<Buffer*, void>)NativeLibrary.GetExport(dogwood, "dogwoodsharp_free_v1");

Console.WriteLine($"cedar abi={cedarAbi()} dogwood abi={dogwoodAbi()}");

const string authorize = """
    {
      "principal": { "type": "User", "id": "alice" },
      "action": { "type": "Action", "id": "read" },
      "resource": { "type": "Document", "id": "report" },
      "context": {},
      "policies": { "staticPolicies": { "allow": "permit(principal, action, resource);" } },
      "entities": []
    }
    """;

static unsafe (uint, string) CedarCall(delegate* unmanaged[Cdecl]<uint, byte*, nuint, Buffer*, uint> call, delegate* unmanaged[Cdecl]<Buffer, void> free, uint op, string json)
{
    var bytes = Encoding.UTF8.GetBytes(json);
    Buffer output = default;
    uint status;
    fixed (byte* input = bytes) status = call(op, input, (nuint)bytes.Length, &output);
    var text = output.Data == null ? "" : Encoding.UTF8.GetString(output.Data, checked((int)output.Length));
    if (output.Data != null) free(output);
    return (status, text);
}

static unsafe (uint, string) DogwoodCall(delegate* unmanaged[Cdecl]<uint, uint, byte*, uint, Buffer*, uint> call, delegate* unmanaged[Cdecl]<Buffer*, void> free, uint op, string json)
{
    var bytes = Encoding.UTF8.GetBytes(json);
    Buffer output = default;
    uint status;
    fixed (byte* input = bytes) status = call(1, op, input, (uint)bytes.Length, &output);
    var text = output.Data == null ? "" : Encoding.UTF8.GetString(output.Data, checked((int)output.Length));
    if (output.Data != null) free(&output);
    return (status, text);
}

var sw = System.Diagnostics.Stopwatch.StartNew();
var r = CedarCall(cedarCall, cedarFree, 0, "{}");
Console.WriteLine($"cedar version: status={r.Item1} text={r.Item2}");
r = CedarCall(cedarCall, cedarFree, 1, authorize);
Console.WriteLine($"cedar authorize: status={r.Item1} text={r.Item2}");
Console.WriteLine($"cedar authorize elapsed_ms={sw.ElapsedMilliseconds}");

var dogReq = "{\"source\":\"permit(principal, action, resource);\",\"policySchema\":\"namespace App { entity User; entity Doc; action \\\"read\\\" appliesTo { principal: [User], resource: [Doc], context: { count: Long } }; }\"}";
sw.Restart();
var d = DogwoodCall(dogwoodCall, dogwoodFree, 0, "{}");
Console.WriteLine($"dogwood identity: status={d.Item1} text={d.Item2}");
d = DogwoodCall(dogwoodCall, dogwoodFree, 3, dogReq);
Console.WriteLine($"dogwood lower: status={d.Item1} text={(d.Item2.Length > 200 ? d.Item2[..200] + "..." : d.Item2)}");
Console.WriteLine($"dogwood lower elapsed_ms={sw.ElapsedMilliseconds}");

// Deep-nesting comparison: what does NATIVE do where WASM crashed at depth 2000?
// Usage: NativeBaseline [cedar|dogwood] [depth ...]
var mode = args.Length > 0 ? args[0] : "cedar";
var depths = args.Length > 1 ? args[1..].Select(int.Parse).ToArray() : new[] { 100, 500, 1000, 2000, 8000, 32000, 100000 };
foreach (var depth in depths)
{
    var nested = new string('(', depth) + "true" + new string(')', depth);
    var deepSource = "permit(principal, action, resource) when { " + nested + " };";
    sw.Restart();
    try
    {
        if (mode == "dogwood")
        {
            var deepJson = "{\"source\":\"" + deepSource + "\"}";
            var dd = DogwoodCall(dogwoodCall, dogwoodFree, 1, deepJson);
            Console.WriteLine($"native dogwood deep parse depth={depth}: status={dd.Item1} elapsed_ms={sw.ElapsedMilliseconds} text={dd.Item2[..Math.Min(300, dd.Item2.Length)]}");
        }
        else if (mode == "cedarbig")
        {
            // Run on a thread with a 256 MiB stack, like a server thread with a large stack.
            var t = new Thread(() =>
            {
                var deepJson = "{\"principal\":{\"type\":\"User\",\"id\":\"alice\"},\"action\":{\"type\":\"Action\",\"id\":\"read\"},\"resource\":{\"type\":\"Document\",\"id\":\"report\"},\"context\":{},\"policies\":{\"staticPolicies\":{\"deep\":\"" + deepSource + "\"}},\"entities\":[]}";
                var dd = CedarCall(cedarCall, cedarFree, 1, deepJson);
                Console.WriteLine($"native cedar BIG-STACK deep authorize depth={depth}: status={dd.Item1} elapsed_ms={sw.ElapsedMilliseconds} text={dd.Item2[..Math.Min(300, dd.Item2.Length)]}");
                Console.Out.Flush();
            }, 256 * 1024 * 1024);
            t.Start();
            t.Join();
        }
        else
        {
            var deepJson = "{\"principal\":{\"type\":\"User\",\"id\":\"alice\"},\"action\":{\"type\":\"Action\",\"id\":\"read\"},\"resource\":{\"type\":\"Document\",\"id\":\"report\"},\"context\":{},\"policies\":{\"staticPolicies\":{\"deep\":\"" + deepSource + "\"}},\"entities\":[]}";
            var dd = CedarCall(cedarCall, cedarFree, 1, deepJson);
            Console.WriteLine($"native cedar deep authorize depth={depth}: status={dd.Item1} elapsed_ms={sw.ElapsedMilliseconds} text={dd.Item2[..Math.Min(300, dd.Item2.Length)]}");
        }
    }
    catch (Exception ex)
    {
        Console.WriteLine($"native {mode} deep depth={depth}: EXCEPTION {ex.GetType().Name}: {ex.Message}");
    }
    Console.Out.Flush();
}

}

[StructLayout(LayoutKind.Sequential)]
unsafe struct Buffer
{
    public byte* Data;
    public nuint Length;
}
