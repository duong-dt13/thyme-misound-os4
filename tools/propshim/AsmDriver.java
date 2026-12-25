import brut.androlib.mod.SmaliMod;
import com.android.tools.smali.dexlib2.Opcodes;
import com.android.tools.smali.dexlib2.writer.builder.DexBuilder;
import com.android.tools.smali.dexlib2.writer.io.FileDataStore;

import java.io.File;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.stream.Stream;

/**
 * Assembles a smali directory tree into a single classes.dex using the
 * smali/baksmali (com.android.tools.smali fork) bundled inside apktool.jar.
 *
 * Usage: java -cp apktool.jar;. AsmDriver <smaliDir> <apiLevel> <outDex>
 */
public class AsmDriver {
    public static void main(String[] args) throws Exception {
        if (args.length != 3) {
            System.err.println("usage: AsmDriver <smaliDir> <apiLevel> <outDex>");
            System.exit(2);
        }
        File smaliDir = new File(args[0]);
        int api = Integer.parseInt(args[1]);
        File outDex = new File(args[2]);

        List<File> files = new ArrayList<>();
        try (Stream<Path> s = Files.walk(smaliDir.toPath())) {
            s.filter(p -> p.toString().endsWith(".smali")).forEach(p -> files.add(p.toFile()));
        }
        Collections.sort(files);
        if (files.isEmpty()) {
            System.err.println("no .smali files under " + smaliDir);
            System.exit(1);
        }

        DexBuilder builder = new DexBuilder(new Opcodes(api, -1));
        int ok = 0;
        for (File f : files) {
            boolean r = SmaliMod.assembleSmaliFile(f, builder, api);
            if (!r) {
                System.err.println("FAILED to assemble: " + f);
                System.exit(1);
            }
            ok++;
        }
        System.out.println("assembled " + ok + " smali files (api=" + api + ")");

        builder.writeTo(new FileDataStore(outDex));
        System.out.println("wrote " + outDex.getAbsolutePath() + " (" + outDex.length() + " bytes)");
    }
}
