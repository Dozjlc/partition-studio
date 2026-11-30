package com.dsh.partitionstudio;

import android.content.Context;
import android.util.Base64;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Arrays;

import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

final class Author {
    private static final String SECRET = "DzjLc!2026@author#pin";
    private static String name = "";
    private static String qq = "";
    private static String appName = "";
    private static boolean loaded = false;

    private Author() {}

    static synchronized boolean load(Context context) {
        if (loaded) return true;
        try (InputStream in = context.getAssets().open("author.dat");
             ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            byte[] buf = new byte[2048];
            int n;
            while ((n = in.read(buf)) != -1) out.write(buf, 0, n);
            byte[] all = Base64.decode(out.toByteArray(), Base64.NO_WRAP);
            if (all.length < 29) return false;
            byte[] iv = Arrays.copyOfRange(all, 0, 12);
            byte[] cipherText = Arrays.copyOfRange(all, 12, all.length);
            byte[] key = MessageDigest.getInstance("SHA-256").digest(
                    SECRET.getBytes(StandardCharsets.UTF_8));
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, new SecretKeySpec(key, "AES"),
                    new GCMParameterSpec(128, iv));
            String plain = new String(cipher.doFinal(cipherText), StandardCharsets.UTF_8);
            String[] lines = plain.split("\\n", -1);
            if (lines.length < 3) return false;
            name = lines[0].trim();
            qq = lines[1].trim();
            appName = lines[2].trim();
            loaded = !name.isEmpty() && !qq.isEmpty() && !appName.isEmpty();
            return loaded;
        } catch (Exception e) {
            return false;
        }
    }

    static String name() {
        return name;
    }

    static String qq() {
        return qq;
    }

    static String appName() {
        return appName.isEmpty() ? "Dozjlc tool" : appName;
    }
}
