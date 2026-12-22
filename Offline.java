import com.android.apksig.ApkSigner;
import java.io.*;
import java.math.BigInteger;
import java.nio.file.*;
import java.security.*;
import java.security.cert.*;
import java.security.interfaces.*;
import java.util.*;

public class Offline {
  static X509Certificate cert;
  static final Base64.Encoder enc = Base64.getEncoder();
  static final Base64.Decoder dec = Base64.getDecoder();
  static class ExternalKey implements PrivateKey, RSAKey {
    public java.security.spec.AlgorithmParameterSpec getParams(){return null;}
    public String getAlgorithm(){return "RSA";}
    public String getFormat(){return null;}
    public byte[] getEncoded(){return null;}
    public BigInteger getModulus(){return ((RSAPublicKey)cert.getPublicKey()).getModulus();}
  }
  public static abstract class Relay extends SignatureSpi {
    ByteArrayOutputStream bytes = new ByteArrayOutputStream();
    final String algo;
    Signature verifier;
    Relay(String a){algo=a;}
    protected void engineInitSign(PrivateKey k) throws InvalidKeyException {
      if(!(k instanceof ExternalKey)) throw new InvalidKeyException();
      bytes.reset(); verifier=null;
    }
    protected void engineInitVerify(PublicKey k) throws InvalidKeyException {
      try {verifier=Signature.getInstance(algo,"SunRsaSign");verifier.initVerify(k);}
      catch(GeneralSecurityException ex){throw new InvalidKeyException(ex);}
    }
    protected void engineUpdate(byte b) throws SignatureException {
      if(verifier==null)bytes.write(b);else verifier.update(b);
    }
    protected void engineUpdate(byte[] b,int off,int n)throws SignatureException{
      if(verifier==null)bytes.write(b,off,n);else verifier.update(b,off,n);
    }
    protected boolean engineVerify(byte[] b)throws SignatureException{return verifier.verify(b);}
    protected byte[] engineSign() throws SignatureException {
      try {
        byte[] data=bytes.toByteArray();bytes.reset();
        String key=HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(data));
        Path file=Path.of("responses",key);
        if(!Files.isRegularFile(file)){
          System.out.println("APK_REQUEST "+algo+" "+key+" "+enc.encodeToString(data));
          throw new SignatureException("Waiting for offline signing");
        }
        byte[] result=dec.decode(Files.readString(file).trim());
        Signature check=Signature.getInstance(algo,"SunRsaSign");
        check.initVerify(cert);check.update(data);
        if(!check.verify(result))throw new SignatureException("Invalid response");
        return result;
      }catch(Exception e){throw new SignatureException(e);}
    }
    protected void engineSetParameter(String k,Object v){throw new UnsupportedOperationException();}
    protected Object engineGetParameter(String k){throw new UnsupportedOperationException();}
  }
  public static class S256 extends Relay {public S256(){super("SHA256withRSA");}}
  public static class S512 extends Relay {public S512(){super("SHA512withRSA");}}
  public static void main(String[] args)throws Exception{
    cert=(X509Certificate)CertificateFactory.getInstance("X.509").generateCertificate(new ByteArrayInputStream(dec.decode(Files.readString(Path.of("public.b64")).trim())));
    Provider p=new Provider("Offline","1.0","Offline APK signing"){};
    p.put("Signature.SHA256withRSA",S256.class.getName());
    p.put("Signature.SHA512withRSA",S512.class.getName());
    Security.insertProviderAt(p,1);
    var config=new ApkSigner.SignerConfig.Builder("release",new ExternalKey(),List.of(cert)).build();
    new ApkSigner.Builder(List.of(config)).setInputApk(new File("staging/intermediate.apk"))
      .setOutputApk(new File("miaomiaoRing-v0.5.4-Android.apk"))
      .setV1SigningEnabled(false).setV2SigningEnabled(true).setV3SigningEnabled(true)
      .setV4SigningEnabled(false).build().sign();
  }
}