<!-- Template: Bug report · Area: Native analysis or decompilation · Interface: Other (test fixture) · Earliest failure stage: Native analysis or reconstruction -->

# NativeAOT producer test no longer compiles: fixture stubs predate the `MethodTable` change in #13548

**Before submitting:** I searched open and closed issues and pull requests (`NativeAotProducer`, `nativeaot stub`). No credentials or private data are included.

## Observed behavior

`src/ghidra/extensions/nativeaot/NativeAotProducer.test.ts` fails when its prerequisites are present. `tests/fixtures/nativeaot-producer/run.py` compiles the shipped `bridge/nativeaot/NativeAotExtension.java` against the controlled API doubles in `tests/fixtures/nativeaot-producer/stubs/`, and `javac` stops:

```text
bridge/nativeaot/NativeAotExtension.java:14: error: cannot find symbol
import nativeaot.objectmodel.MethodTable;
                            ^
  symbol:   class MethodTable
  location: package nativeaot.objectmodel
bridge/nativeaot/NativeAotExtension.java:27: error: cannot find symbol
    private Map<String, MethodTable> tablesByTypePath = Map.of();
bridge/nativeaot/NativeAotExtension.java:87: error: cannot find symbol
            Map<String, MethodTable> typeIndex = new HashMap<>();
3 errors
```

The test reports `Command failed; inspect its exit status and diagnostics.` with `exitCode: 1`.

Cause: 824a994ad7 (#13548, "index NativeAOT MethodTables by type path", 2026-11-22) changed `NativeAotExtension.java` and `NativeAotTypeMetadata.java` but not the fixture stubs, which drifted in two places:

1. `stubs/nativeaot/objectmodel/` has no `MethodTable` class. The extension now imports `nativeaot.objectmodel.MethodTable`, keeps a `Map<String, MethodTable>`, and iterates `manager.getMethodTables()` as `MethodTable`. The stub `MethodTableManager` still returns its own nested `MethodTableManager.Table`.
2. The stub `NativeAotTypeMetadata.describe(...)` keeps the old signature, without the `Map<String, MethodTable> tablesByTypePath` parameter the extension now passes. Once (1) is fixed, `javac` reports `method describe in class NativeAotTypeMetadata cannot be applied to given types` at `NativeAotExtension.java:141`.

## Why CI did not catch it

The test is `it.skipIf(!process.env.JAVA_HOME || !process.env.GSON_JAR)`, and no workflow under `.github/workflows/` sets `GSON_JAR`. The test therefore skips in CI and has not run since #13548.

## Reproduction

On upstream `main` at `5f08fc1f95` (and at `2c0741f48`), Linux x86_64, Node 24.24.0, OpenJDK 25.0.5.1, with Ghidra 12.2's bundled Gson:

```bash
export JAVA_HOME=/path/to/jdk-21-or-newer
export GSON_JAR=/path/to/ghidra/Ghidra/Framework/Generic/lib/gson-2.13.2.jar
npm run test:focused -- src/ghidra/extensions/nativeaot/NativeAotProducer.test.ts
# or directly:
python3 -S tests/fixtures/nativeaot-producer/run.py --json
```

Result: 1 failed (the `javac` errors above). The same happens offline (`bwrap --unshare-net`).

## Expected behavior

The fixture compiles against the current extension, and the test passes: the probe reports `["failed", "failed", "complete", "partial"]`, and each report passes `validateNativeAotReport`.

## Impact and scope

Test-only. Shipped behavior is unaffected, but the only test that compiles and runs the shipped NativeAOT producer has been broken since #13548, so regressions in `NativeAotExtension.java` go unnoticed.

## Suggested fix (verified locally)

Bring the stubs in line with the shipped API:

```diff
--- a/tests/fixtures/nativeaot-producer/stubs/nativeaot/objectmodel/MethodTableManager.java
+++ b/tests/fixtures/nativeaot-producer/stubs/nativeaot/objectmodel/MethodTableManager.java
@@ -1,7 +1,5 @@
 package nativeaot.objectmodel;
 import java.util.List;
-import ghidra.program.model.address.Address;
-import ghidra.program.model.data.DataType;
 import ghidra.program.model.listing.Program;
 import nativeaot.rtr.ReadyToRunDirectory;
 public class MethodTableManager {
@@ -10,12 +8,7 @@
     public Object getObjectMT(){return this;}
     public Object getStringMT(){return this;}
     public int getMethodTableCount(){return 1;}
-    public Table getMethodTable(long n){if(failAudit) throw new IllegalStateException("audit failure");
-return new Table();}
-    public List<Table> getMethodTables(){return List.of(new Table());}
-    public static class Table {
-    public Address getAddress(){return new Address(1);}
-    public DataType getMTType(){if(failTypes) throw new IllegalStateException("type failure");
-return new DataType();}
-    public DataType getInstanceType(){return new DataType();}
-} }
+    public MethodTable getMethodTable(long n){if(failAudit) throw new IllegalStateException("audit failure");
+return new MethodTable();}
+    public List<MethodTable> getMethodTables(){return List.of(new MethodTable());}
+}
--- /dev/null
+++ b/tests/fixtures/nativeaot-producer/stubs/nativeaot/objectmodel/MethodTable.java
@@ -0,0 +1,9 @@
+package nativeaot.objectmodel;
+import ghidra.program.model.address.Address;
+import ghidra.program.model.data.DataType;
+public class MethodTable {
+    public Address getAddress(){return new Address(1);}
+    public DataType getMTType(){if(MethodTableManager.failTypes) throw new IllegalStateException("type failure");
+return new DataType();}
+    public DataType getInstanceType(){return new DataType();}
+}
--- a/tests/fixtures/nativeaot-producer/stubs/rea/extensions/nativeaot/NativeAotTypeMetadata.java
+++ b/tests/fixtures/nativeaot-producer/stubs/rea/extensions/nativeaot/NativeAotTypeMetadata.java
@@ -4,7 +4,9 @@
 import ghidra.program.model.data.DataType;
 import ghidra.program.model.listing.Program;
 import ghidra.util.task.TaskMonitor;
+import java.util.Map;
+import nativeaot.objectmodel.MethodTable;
 import nativeaot.objectmodel.MethodTableManager;
 final class NativeAotTypeMetadata {
-    static JsonObject describe(Program p,MethodTableManager m,NativeAotDirectory.Located l,DataType t,JsonObject r,JsonObject d,TaskMonitor x){return null;}
+    static JsonObject describe(Program p,MethodTableManager m,Map<String,MethodTable> tables,NativeAotDirectory.Located l,DataType t,JsonObject r,JsonObject d,TaskMonitor x){return null;}
 }
```

With this change, on the same host, the probe returns `["failed", "failed", "complete", "partial"]` with reasons `frozen-object-annotation: audit failure`, `frozen-object-annotation: type failure`, `null`, `null`, and the vitest test passes (1/1).

To stop this from recurring, consider running the test in an existing Java-equipped workflow with `GSON_JAR` pointing at a pinned Gson jar (Ghidra ships one at `Ghidra/Framework/Generic/lib/`), so that stub drift fails CI instead of skipping silently.

**REA version:** source revision `5f08fc1f95` (also `2c0741f48`, rea-agents 7.1.0) · **Runtime:** Linux x86_64 (Omarchy), Node 24.24.0, OpenJDK 25.0.5.1, Gson 2.13.2 · **Interface:** test fixture (`npm run test:focused`).
