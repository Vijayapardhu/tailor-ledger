package in.selvedge.tailor_book;

import java.util.HashMap;
import java.util.Map;

/** Bounded, offline estimate on a downscaled RGB image. No customer data leaves the device. */
final class CoverFeatures {
    final String colour, pattern;

    private static String shade(int rgb) {
        int r = rgb >> 16 & 255, g = rgb >> 8 & 255, b = rgb & 255;
        int max = Math.max(r, Math.max(g,b)), d = max - Math.min(r, Math.min(g,b));
        if (max < 42) return "black";
        if (d < Math.max(14, max * .085)) return max > 190 ? "white" : "grey";
        double h = 60.0 * (max == r ? (g-b)/(double)d :
                max == g ? 2+(b-r)/(double)d : 4+(r-g)/(double)d);
        if (h < 0) h += 360;
        // Include pale rose and saturated hot pink while keeping scarlet separate.
        if (h >= 312 && h < 349 || (h >= 349 || h < 8) && max > 158 && d < max*.55)
            return "pink";
        if (h < 14 || h >= 349) return "red";
        if (h < 43) return max < 170 ? "brown" : "orange";
        if (h < 69) return "yellow";
        if (h < 166) return "green";
        if (h < 193) return "cyan";
        if (h < 258) return "blue";
        return "purple";
    }

    CoverFeatures(int[] pixels, int width, int height) {
        int left = width/8, top = height/8, right = width-left, bottom = height-top;
        Map<String,Integer> votes = new HashMap<>();
        String[] names = new String[pixels.length];
        int total = 0, lightGrey=0;
        for (int y=top; y<bottom; y++) for (int x=left; x<right; x++) {
            int i=y*width+x;
            int weight = Math.abs(2*x-width)<width/2 && Math.abs(2*y-height)<height/2 ? 3 : 1;
            String name = names[i] = shade(pixels[i]);
            if ("grey".equals(name) && (pixels[i] >> 8 & 255)>155) lightGrey+=weight;
            votes.put(name, votes.getOrDefault(name,0)+weight);
            total += weight;
        }
        // Shaded white plastic often has both bright and dim neutral patches.
        if (votes.getOrDefault("white",0)>total*.04 && lightGrey>total*.12) {
            votes.put("white",votes.get("white")+lightGrey);
            votes.put("grey",votes.get("grey")-lightGrey);
        }
        String winner = "";
        int best=0, next=0;
        for (Map.Entry<String,Integer> v : votes.entrySet()) {
            int n=v.getValue();
            if (n>best) { next=best; best=n; winner=v.getKey(); }
            else next=Math.max(next,n);
        }
        colour = best > total*.40 && best-next > total*.12 ? winner : "";
        if (colour.isEmpty()) { pattern=""; return; }

        // Flood-fill contrasting islands. Ignore partial motifs and connected folds.
        int[] queue=new int[pixels.length];
        boolean[] ink=new boolean[pixels.length];
        for (int i=0; i<ink.length; i++) ink[i]=names[i]!=null && !colour.equals(names[i]);
        int stars=0, dots=0;
        int[] offsets={1,-1,width,-width};
        for (int start=0; start<ink.length; start++) {
            if (!ink[start]) continue;
            int n=1, minX=width, minY=height, maxX=0, maxY=0;
            queue[0]=start;
            ink[start]=false;
            for (int j=0; j<n; j++) {
                int i=queue[j], x=i%width, y=i/width;
                minX=Math.min(minX,x); maxX=Math.max(maxX,x);
                minY=Math.min(minY,y); maxY=Math.max(maxY,y);
                for (int delta:offsets) {
                    int k=i+delta;
                    if (k>=0 && k<ink.length && ink[k]) {ink[k]=false; queue[n++]=k;}
                }
            }
            int w=maxX-minX+1, h=maxY-minY+1;
            if (minX<=left || minY<=top || maxX>=right-1 || maxY>=bottom-1 ||
                    Math.min(w,h)<10 || Math.max(w,h)>Math.min(width,height)*.38 ||
                    w>h*1.35 || h>w*1.35) continue;
            double fill=n/(double)(w*h);
            double strength=fiveFold(queue,n,width);
            if (fill>.17 && fill<.59 && strength>.125) stars++;
            if (fill>.70 && fill<.86 && strength<.05 && Math.abs(w-h)<=.12*w) dots++;
        }
        pattern = stars>=2 && dots<3 ? "stars" : dots>=3 && stars==0 ? "dots" : "";
    }

    // Magnitude of the fifth angular harmonic, independent of motif rotation.
    private static double fiveFold(int[] points,int n,int width) {
        double cx=0,cy=0,cos=0,sin=0;
        for (int i=0;i<n;i++) {cx+=points[i]%width; cy+=points[i]/width;}
        cx/=n; cy/=n;
        for (int i=0;i<n;i++) {
            double a=5*Math.atan2(points[i]/width-cy,points[i]%width-cx);
            cos+=Math.cos(a); sin+=Math.sin(a);
        }
        return Math.hypot(cos,sin)/n;
    }
}
