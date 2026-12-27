package in.selvedge.tailor_book;
import java.awt.*;
import java.awt.image.BufferedImage;

class CoverFeaturesTest {
    static void check(int rgb,String expected,String shape,int count,String pattern) {
        BufferedImage b=new BufferedImage(384,384,BufferedImage.TYPE_INT_RGB);
        Graphics2D g=b.createGraphics();
        g.setColor(Color.DARK_GRAY); g.fillRect(0,0,384,384);
        g.setColor(new Color(rgb));g.fillRect(70,70,244,244);
        g.setColor(Color.WHITE);
        for(int i=0;i<count;i++) {
            int x=133+i%2*110,y=133+i/2*110;
            if(shape.equals("dots")) g.fillOval(x-18,y-18,36,36);
            else if(shape.equals("letters")) g.drawString("WTSC",x,y);
            else {
                Polygon p=new Polygon();
                for(int j=0;j<10;j++) {
                    double a=j*Math.PI/5+i*.37;
                    int r=j%2==0?26:11;
                    p.addPoint(x+(int)Math.round(r*Math.cos(a)),y+(int)Math.round(r*Math.sin(a)));
                }
                g.fillPolygon(p);
            }
        }
        g.dispose();
        CoverFeatures f=new CoverFeatures(b.getRGB(0,0,384,384,null,0,384),384,384);
        if(!f.colour.equals(expected)||!f.pattern.equals(pattern))
            throw new AssertionError(shape+" expected "+expected+" "+pattern+" got "+f.colour+" "+f.pattern);
    }
    public static void main(String[] args) throws Exception {
        if(args.length>0){
            BufferedImage src=javax.imageio.ImageIO.read(new java.io.File(args[0]));
            int w=288,h=384;
            BufferedImage scaled=new BufferedImage(w,h,BufferedImage.TYPE_INT_RGB);
            Graphics2D canvas=scaled.createGraphics();
            canvas.drawImage(src,0,0,w,h,null);
            canvas.dispose();
            CoverFeatures result=new CoverFeatures(scaled.getRGB(0,0,w,h,null,0,w),w,h);
            System.out.println("Reference photo colour="+result.colour+" pattern="+result.pattern);
        }
        check(0xffb6c1,"pink","stars",4,"stars");
        check(0xff1493,"pink","stars",1,"");
        check(0xff69b4,"pink","dots",4,"dots");
        check(0xffe2ee,"pink","letters",2,"");
        check(0xff0000,"red","plain",0,"");
        check(0x2045cc,"blue","stars",3,"stars");
        check(0xaaaaaa,"grey","plain",0,"");
        check(0xfafafa,"white","plain",0,"");
        int[] split=new int[384*384];
        java.util.Arrays.fill(split,0,split.length/2,0xff69b4);
        if (!new CoverFeatures(split,384,384).colour.isEmpty()) throw new AssertionError("ambiguous");
        System.out.println("9 synthetic cover checks passed");
    }
}