package com.k2fsa.sherpa.onnx.tts.engine;

import android.app.Instrumentation;
import android.os.Bundle;
import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import org.json.JSONObject;
import java.util.*;

public final class VoiceImport extends Instrumentation {
    private static String hash(File file) throws Exception {
        MessageDigest d = MessageDigest.getInstance("SHA-256");
        try (InputStream in = new FileInputStream(file)) {
            byte[] block = new byte[65536];
            int n;
            while ((n = in.read(block)) > 0) d.update(block, 0, n);
        }
        StringBuilder hex = new StringBuilder();
        for (byte b : d.digest()) hex.append(String.format(Locale.ROOT, "%02x", b & 255));
        return hex.toString();
    }
    @Override public void onCreate(Bundle args) {
        super.onCreate(args);
        new Thread(() -> restore(args)).start();
    }
    private void restore(Bundle args) {
        Bundle result = new Bundle();
        try {
            File root = getTargetContext().getExternalFilesDir(null);
            File data = getTargetContext().getDataDir();
            File stage = new File(getTargetContext().getCacheDir(), "voice-import");
            if (!stage.mkdir()) throw new IOException("Existing import");
            try (java.net.Socket socket = new java.net.Socket("127.0.0.1", Integer.parseInt(args.getString("port")))) {
                socket.setSoTimeout(60000);
                socket.getOutputStream().write((args.getString("nonce")+"\n").getBytes("UTF-8"));
                java.util.zip.ZipInputStream input = new java.util.zip.ZipInputStream(new BufferedInputStream(socket.getInputStream()));
                java.util.zip.ZipEntry entry;
                while ((entry = input.getNextEntry()) != null) {
                    File file = new File(stage,entry.getName());
                    if (!file.getCanonicalPath().startsWith(stage.getCanonicalPath()+"/") || entry.isDirectory()) throw new IOException("Unsafe path");
                    file.getParentFile().mkdirs();
                    Files.copy(input,file.toPath());
                }
            }
            File manifest = new File(stage,"manifest.json");
            if (args == null || !hash(manifest).equals(args.getString("digest"))) throw new IOException("Manifest mismatch");
            JSONObject entries = new JSONObject(new String(Files.readAllBytes(manifest.toPath()), "UTF-8"));
            Map<File,File> copies = new LinkedHashMap<>();
            for (Iterator<String> it = entries.keys(); it.hasNext();) {
                String path = it.next();
                boolean model = path.startsWith("external/");
                if (!model && !path.matches("databases/Languages[.]db(-wal|-shm|-journal)?|shared_prefs/[a-zA-Z0-9_.-]+[.]xml")) throw new IOException("Invalid path");
                File from = new File(stage,path);
                if (!from.getCanonicalPath().startsWith(stage.getCanonicalPath()+"/") ||
                    !hash(from).equals(entries.getString(path))) throw new IOException("Data mismatch: "+path);
                {
                    File to = model ? new File(root,path.substring(9)) : new File(data,path);
                    if (model && !to.getCanonicalPath().startsWith(root.getCanonicalPath()+"/")) throw new IOException("Bad model path");
                    if (to.exists()) throw new IOException("Target already initialized");
                    copies.put(from,to);
                }
            }
            if (!entries.has("databases/Languages.db")) throw new IOException("Missing DB");
            List<File> created = new ArrayList<>();
            try {
                for (Map.Entry<File,File> entry : copies.entrySet()) {
                    File to = entry.getValue();
                    to.getParentFile().mkdirs();
                    Files.copy(entry.getKey().toPath(),to.toPath());
                    created.add(to);
                    if (!hash(to).equals(hash(entry.getKey()))) throw new IOException("Copy mismatch");
                }
            } catch (Exception e) {
                for (File f : created) f.delete();
                throw e;
            }
            for (File f : copies.keySet()) f.delete();
            manifest.delete();
            result.putString("migration","VERIFIED_"+entries.length());
            finish(-1,result);
        } catch (Exception failure) {
            result.putString("migration","FAILED_"+failure.toString());
            finish(0,result);
        }
    }
}
