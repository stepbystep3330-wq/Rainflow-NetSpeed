import Cocoa
func clamp(_ x:Double)->Double { max(0,min(1,x)) }
func ease(_ x:Double)->Double {let k=clamp(x);return k*k*(3-2*k)}
func tint(_ n:Int,_ a:Double=1)->NSColor {
    NSColor(srgbRed:Double(n>>16)/255,green:Double(n>>8&255)/255,blue:Double(n&255)/255,alpha:clamp(a))
}
// Local canvas is 30 × 22 points, origin at the bottom left.
func weather(_ m:Motion,light:Bool) {
    let c=NSGraphicsContext.current!.cgContext
    func line(_ x:Double,_ y:Double,_ u:Double,_ v:Double,_ width:Double,_ rgb:Int,_ a:Double=1){
        c.setLineCap(.round);c.setLineWidth(width);c.setStrokeColor(tint(rgb,a).cgColor)
        c.move(to:CGPoint(x:x,y:y));c.addLine(to:CGPoint(x:u,y:v));c.strokePath()
    }
    func disk(_ x:Double,_ y:Double,_ r:Double,_ rgb:Int,_ a:Double=1){
        c.setFillColor(tint(rgb,a).cgColor)
        c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
    }
    let s=m.sun, a=m.amount, wet=ease(a/0.22),fall=ease((a-0.44)/0.48)
    if s>0 {
        c.saveGState();c.setAlpha(s);c.beginTransparencyLayer(auxiliaryInfo:nil)
        c.translateBy(x:15+5*(1-s),y:11+3*(1-s))
        c.scaleBy(x:0.55+0.45*s,y:0.55+0.45*s)
        for i in 0..<10 {
            let t=Double(i)*2*Double.pi/10+m.angle
            line(7.6*cos(t),7.6*sin(t),9.6*cos(t),9.6*sin(t),1.72,light ? 0xffba32:0xf58c12)
        }
        disk(0,0,6.1,0xef861b);disk(0,0.4,5.65,0xffc130)
        disk(-0.55,1,4.8,0xffd741)
        line(-3.5,1.7,-2.2,3.1,1.35,0xfff5a3)
        c.endTransparencyLayer();c.restoreGState()
    }
    guard s<1 else{return}
    c.saveGState()
    c.setAlpha(1-s);c.beginTransparencyLayer(auxiliaryInfo:nil)
    c.translateBy(x:-3*s,y:-1.6*s)
    let snowWet=ease(a/0.065)
    let base=6.1+4.9*(wet+(snowWet-wet)*m.snow)
    let blue=light ? 0x55cfff:0x087cda
    if wet>0 && m.snow<1 {
        c.saveGState();c.setAlpha(1-m.snow);c.beginTransparencyLayer(auxiliaryInfo:nil)
        c.saveGState();c.clip(to:CGRect(x:2,y:0.5,width:26,height:base+2))
        for i in 0..<7 {
            let j=Double(i)
            let x=15+(j-3)*(2.43+0.4*a)
            let power=wet*(i%2==1 ? 1:ease((a-0.16-abs(j-3)*0.05)/0.35))
            let phase=(m.flow*(0.88+0.12*sin(j*4))+j*0.618).truncatingRemainder(dividingBy:1)
            if fall>0 {line(x,base+1,x,1.8,2.8,i%2==0 ? 0x2387eb:0x21b6ef,fall*0.82)}
            for k in [-1.0,0.0] {
                let y=base+1-(phase+k)*(base+4)
                line(x,y,x-0.7*(1-fall),y-1.5-3.7*a,1.55+0.35*a,fall>0 ? 0x82e8ff:blue,power*(fall>0 ? fall:1))
                if fall>0 {line(x,y,x-0.7*(1-fall),y-1.5-3.7*a,1.55+0.35*a,blue,power*(1-fall))}
            }
            if fall>0 {disk(x,1.6,1.1+0.7*abs(sin(j+m.flow*4)),light ? 0xc9f8ff:0x51c4fc,fall)}
        }
        c.restoreGState()
        c.endTransparencyLayer();c.restoreGState()
    }
    if snowWet>0 && m.snow>0 {
        c.saveGState();c.setAlpha(m.snow*snowWet);c.beginTransparencyLayer(auxiliaryInfo:nil)
        let ice=light ? 0xf0fcff:0x1476be
        // Fade from falling snow to a blizzard between 2 and 60 MB/s.
        let start=intensity(2_000_000), peak=intensity(60_000_000)
        let wind=ease((a-start)/(peak-start))
        let slope=wind*(0.135+0.026*sin(m.flow*1.2)+0.009*sin(m.flow*2.3))
        func frac(_ x:Double)->Double { x-floor(x) }
        // Draw entirely behind the filled cloud. Each particle vanishes before its lower tip touches the canvas.
        if wind>0 {
            for i in 0..<42 {
                let j=Double(i), depth=frac(sin(j*73.17+2.1)*4561.387)
                let p=frac(m.flow*(0.39+0.47*depth)+frac(sin(31.11*j+1.4)*245.31))
                let y=base+1.15-(base+0.35)*p
                let lane=6.9+16.0*frac(j*0.381966+0.08)
                let drift=slope*(0.90+0.1*depth)
                let x=lane-(base-y)*drift+0.14*sin(4.2*p+j)
                let opacity=ease((wind-0.59*frac(j*0.41421))/0.41)*ease((y-0.85)/2.35)*ease((base+1.15-y)/1.1)
                let length=wind*(0.82+depth*2.3)
                line(x,y,x+length*drift,y+length,0.29+0.49*depth,light ? 0xb9e6ff:0x1270b0,opacity*(0.14+0.27*depth))
                disk(x,y,0.26+0.33*depth,light ? (i%3==0 ? 0x94daff:0xf5ffff) : (i%3==0 ? 0x1476be:0x3395ce),opacity*(0.52+0.29*depth))
            }
        }
        for i in 0..<9 {
            let j=Double(i),large=i<3
            let phase=frac(m.flow*(0.43+0.055*sin(j*3.2))+j*0.384)
            let radius=large ? 1.87+0.29*a : 0.71+0.27*a
            let extent=radius+(large ? 0.50:0)
            let top=base+extent+0.22
            let y=top-phase*(top-extent)
            let lane=large ? 8.7+6.55*j : 6.75+3.30*(j-3)
            let x=lane+sin(phase*5.0+j*2)*0.30 - slope*(base-y)
            let fade=ease((y-extent-0.12)/(large ? 2.40:2.0))*ease((top-y)/1.5)
            if fade <= 0 {continue}
            if large {
                c.saveGState();c.setAlpha(fade);c.beginTransparencyLayer(auxiliaryInfo:nil)
                for k in 0..<3 {
                    let t=Double(k)*Double.pi/3+0.67*m.flow+j+wind*phase*0.77
                    let dx=radius*cos(t),dy=radius*sin(t)
                    line(x-dx,y-dy,x+dx,y+dy,1.0,ice)
                }
                disk(x,y,0.67,light ? 0x9ae6ff:0x58bdf7)
                c.endTransparencyLayer();c.restoreGState()
            } else {
                disk(x,y,radius,light ? 0xa8eaff:0x207fdf,fade*ease((a-0.14-(j-3)*0.084)/0.34))
            }
        }
        c.endTransparencyLayer();c.restoreGState()
    }
    c.translateBy(x:0,y:base)
    let p=NSBezierPath();p.move(to:NSPoint(x:7,y:0))
    func curve(_ x:Double,_ y:Double,_ x1:Double,_ y1:Double,_ x2:Double,_ y2:Double){
        p.curve(to:NSPoint(x:x,y:y),controlPoint1:NSPoint(x:x1,y:y1),controlPoint2:NSPoint(x:x2,y:y2))
    }
    curve(8.9,6.7,2.5,0,2.1,7.5)
    curve(19.5,7.2,10.2,12.3,17.8,12.2)
    curve(22.5,0,26.5,8.8,28.2,0)
    p.close();p.lineWidth=0.9
    tint(light ? 0x5782af:0x30669b,0.82).setStroke();p.stroke()
    NSGradient(starting:tint(light ? 0xacd4f6:0x73b4e5),ending:tint(0xf7fcff))!.draw(in:p,angle:90)
    c.endTransparencyLayer();c.restoreGState()
}
