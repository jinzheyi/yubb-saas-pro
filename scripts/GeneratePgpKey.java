import org.bouncycastle.bcpg.ArmoredOutputStream;
import org.bouncycastle.bcpg.HashAlgorithmTags;
import org.bouncycastle.bcpg.SymmetricKeyAlgorithmTags;
import org.bouncycastle.bcpg.sig.KeyFlags;
import org.bouncycastle.crypto.generators.RSAKeyPairGenerator;
import org.bouncycastle.crypto.params.RSAKeyGenerationParameters;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.bouncycastle.openpgp.*;
import org.bouncycastle.openpgp.operator.PGPDigestCalculator;
import org.bouncycastle.openpgp.operator.bc.BcPBESecretKeyEncryptorBuilder;
import org.bouncycastle.openpgp.operator.bc.BcPGPContentSignerBuilder;
import org.bouncycastle.openpgp.operator.bc.BcPGPDigestCalculatorProvider;
import org.bouncycastle.openpgp.operator.bc.BcPGPKeyPair;

import java.io.*;
import java.math.BigInteger;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.security.Security;
import java.util.Date;

public class GeneratePgpKey {

    public static void main(String[] args) throws Exception {
        Security.addProvider(new BouncyCastleProvider());

        String userId = "Jin Zheyi <jin_zheyicn@qq.com>";
        char[] pass = "".toCharArray(); // 无密码私钥，便于自动化与 sign-maven-plugin

        System.out.println("1. 正在生成 RSA 2048 密钥对 (User: " + userId + ")...");
        RSAKeyPairGenerator kpg = new RSAKeyPairGenerator();
        kpg.init(new RSAKeyGenerationParameters(
                BigInteger.valueOf(0x10001), new SecureRandom(), 2048, 12));

        BcPGPKeyPair keyPair = new BcPGPKeyPair(PGPPublicKey.RSA_GENERAL, kpg.generateKeyPair(), new Date());

        PGPSignatureSubpacketGenerator signSubpackets = new PGPSignatureSubpacketGenerator();
        signSubpackets.setKeyFlags(false, KeyFlags.SIGN_DATA | KeyFlags.CERTIFY_OTHER);
        signSubpackets.setPreferredSymmetricAlgorithms(false, new int[]{SymmetricKeyAlgorithmTags.AES_256, SymmetricKeyAlgorithmTags.AES_192, SymmetricKeyAlgorithmTags.AES_128});
        signSubpackets.setPreferredHashAlgorithms(false, new int[]{HashAlgorithmTags.SHA512, HashAlgorithmTags.SHA384, HashAlgorithmTags.SHA256});

        PGPDigestCalculator sha1Calc = new BcPGPDigestCalculatorProvider().get(HashAlgorithmTags.SHA1);

        PGPKeyRingGenerator keyRingGen = new PGPKeyRingGenerator(
                PGPSignature.POSITIVE_CERTIFICATION,
                keyPair,
                userId,
                sha1Calc,
                signSubpackets.generate(),
                null,
                new BcPGPContentSignerBuilder(keyPair.getPublicKey().getAlgorithm(), HashAlgorithmTags.SHA512),
                new BcPBESecretKeyEncryptorBuilder(SymmetricKeyAlgorithmTags.NULL).build(pass)
        );

        PGPPublicKeyRing pubRing = keyRingGen.generatePublicKeyRing();
        PGPSecretKeyRing secRing = keyRingGen.generateSecretKeyRing();

        String userHome = System.getProperty("user.home");
        File m2Dir = new File(userHome, ".m2");
        m2Dir.mkdirs();

        File secFile = new File(m2Dir, "sign-key.asc");
        File pubFile = new File(m2Dir, "sign-key-pub.asc");

        try (ArmoredOutputStream aos = new ArmoredOutputStream(new FileOutputStream(secFile))) {
            secRing.encode(aos);
        }

        ByteArrayOutputStream pubBaos = new ByteArrayOutputStream();
        try (ArmoredOutputStream aos = new ArmoredOutputStream(new FileOutputStream(pubFile))) {
            pubRing.encode(aos);
        }
        try (ArmoredOutputStream aos = new ArmoredOutputStream(pubBaos)) {
            pubRing.encode(aos);
        }

        String pubArmored = pubBaos.toString(StandardCharsets.UTF_8.name());

        long keyIdLong = pubRing.getPublicKey().getKeyID();
        String keyIdHex = String.format("%016X", keyIdLong);
        byte[] fpBytes = pubRing.getPublicKey().getFingerprint();
        StringBuilder fpSb = new StringBuilder();
        for (byte b : fpBytes) {
            fpSb.append(String.format("%02X", b));
        }

        System.out.println("2. 密钥已生成:");
        System.out.println("   Key ID:      " + keyIdHex);
        System.out.println("   Fingerprint: " + fpSb.toString());
        System.out.println("   私钥文件:    " + secFile.getAbsolutePath());
        System.out.println("   公钥文件:    " + pubFile.getAbsolutePath());

        System.out.println("3. 正在上传公钥至 Ubuntu KeyServer (hkp://keyserver.ubuntu.com)...");
        try {
            uploadToUbuntuKeyServer(pubArmored);
            System.out.println("   -> Ubuntu KeyServer 上传成功！");
        } catch (Exception e) {
            System.err.println("   [警告] 上传到 keyserver.ubuntu.com 失败: " + e.getMessage());
        }

        System.out.println("4. 正在上传公钥至 keys.openpgp.org...");
        try {
            uploadToKeysOpenPgpOrg(pubArmored);
            System.out.println("   -> keys.openpgp.org 上传成功！");
        } catch (Exception e) {
            System.err.println("   [警告] 上传到 keys.openpgp.org 失败: " + e.getMessage());
        }

        System.out.println("=== PGP 密钥准备完毕 ===");
    }

    private static void uploadToUbuntuKeyServer(String armoredKey) throws Exception {
        URL url = new URL("https://keyserver.ubuntu.com/pks/add");
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod("POST");
        conn.setDoOutput(true);
        conn.setRequestProperty("Content-Type", "application/x-www-form-urlencoded");
        String data = "keytext=" + URLEncoder.encode(armoredKey, "UTF-8");
        try (OutputStream os = conn.getOutputStream()) {
            os.write(data.getBytes(StandardCharsets.UTF_8));
        }
        int code = conn.getResponseCode();
        if (code < 200 || code >= 300) {
            throw new RuntimeException("HTTP response code: " + code);
        }
    }

    private static void uploadToKeysOpenPgpOrg(String armoredKey) throws Exception {
        URL url = new URL("https://keys.openpgp.org/pks/add");
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod("POST");
        conn.setDoOutput(true);
        conn.setRequestProperty("Content-Type", "application/x-www-form-urlencoded");
        String data = "keytext=" + URLEncoder.encode(armoredKey, "UTF-8");
        try (OutputStream os = conn.getOutputStream()) {
            os.write(data.getBytes(StandardCharsets.UTF_8));
        }
        int code = conn.getResponseCode();
        if (code < 200 || code >= 300) {
            throw new RuntimeException("HTTP response code: " + code);
        }
    }
}
