package org.eu.mumulhl.ciyue;
import java.nio.file.*;
class Givia {
 native long create();
 native void destroy(long h);
 native byte[] decode(long h,String path,byte[] pcm);
 public static void main(String[] args)throws Exception{
 System.loadLibrary("ciyue_givia");
 Givia g=new Givia();
 long h=g.create();
 for(int i=0;i<10;i++){
 byte[] pcm=Files.readAllBytes(Path.of("asrbench/"+i+".pcm"));
 long t=System.nanoTime();
 String s=new String(g.decode(h,"/tmp/givia.gguf",pcm),"UTF-8");
 System.out.println("BENCH givia "+i+" "+pcm.length/32000.0+" "+(System.nanoTime()-t)/1000000+" "+s);
 }
 g.destroy(h);
 }
}