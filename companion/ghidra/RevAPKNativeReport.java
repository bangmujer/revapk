// Produce a bounded local report of detected functions and pseudo-C.
// @category RevAPK
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.program.model.listing.Function;
import ghidra.program.model.listing.FunctionIterator;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.nio.charset.StandardCharsets;
import java.io.BufferedWriter;

public class RevAPKNativeReport extends GhidraScript {
    @Override
    public void run() throws Exception {
        String[] args = getScriptArgs();
        if (args.length != 2 || currentProgram == null) {
            throw new IllegalArgumentException("Output and function limit required");
        }
        int max = Integer.parseInt(args[1]);
        if (max < 1 || max > 25) throw new IllegalArgumentException("Invalid limit");
        DecompInterface decompiler = new DecompInterface();
        try {
            if (!decompiler.openProgram(currentProgram)) {
                throw new IllegalStateException("Cannot open program");
            }
            try (BufferedWriter writer = Files.newBufferedWriter(Path.of(args[0]),
                    StandardCharsets.UTF_8, StandardOpenOption.CREATE_NEW, StandardOpenOption.WRITE)) {
                writer.write("REVAPK_NATIVE_REPORT_V1\n");
                writer.write("Static analysis of detected functions. No execution.\n");
                FunctionIterator functions = currentProgram.getFunctionManager().getFunctions(true);
                int seen = 0;
                int budget = 180000;
                while (functions.hasNext() && seen < max && budget > 0) {
                    monitor.checkCancelled();
                    Function function = functions.next();
                    if (function.isExternal()) continue;
                    seen++;
                    String name = function.getName().replaceAll("[\\r\\n\\p{Cntrl}]", "_");
                    if (name.length() > 200) name = name.substring(0, 200);
                    writer.write("\n=== " + name + " ===\n");
                    DecompileResults result = decompiler.decompileFunction(function, 5, monitor);
                    if (result.decompileCompleted() && result.getDecompiledFunction() != null) {
                        String code = result.getDecompiledFunction().getC();
                        int length = Math.min(code.length(), Math.min(12000, budget));
                        writer.write(code.substring(0, length));
                        budget -= length;
                        if (length < code.length()) writer.write("\n[Output truncated]\n");
                    } else {
                        writer.write("[Decompiler did not complete]\n");
                    }
                }
                writer.write("\nFunctions visited: " + seen + "\n");
                writer.write("REVAPK_REPORT_END\n");
            }
        } finally {
            decompiler.dispose();
        }
    }
}
