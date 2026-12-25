import com.android.tools.smali.baksmali.Baksmali;
import com.android.tools.smali.dexlib2.Opcodes;
import com.android.tools.smali.dexlib2.dexbacked.DexBackedDexFile;

import java.io.File;
import java.io.IOException;

/** BaksmaliDriver <inDex> <outDir> */
public class BaksmaliDriver {
    public static void main(String[] args) throws Exception {
        byte[] data = java.nio.file.Files.readAllBytes(new File(args[0]).toPath());
        DexBackedDexFile dex = DexBackedDexFile.fromBuffer(new Opcodes(33, -1), data);
        Baksmali.disassembleDexFile(dex, new File(args[1]), 4, null);
        System.out.println("disassembled to " + args[1]);
    }
}
