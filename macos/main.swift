import Cocoa
import Network

final class Display:NSView {
    var motion=Motion(),text=""
    override func hitTest(_ point:NSPoint)->NSView? {nil}
    override func draw(_ dirtyRect:NSRect) {
        let c=NSGraphicsContext.current!.cgContext
        c.clear(bounds)
        let light=effectiveAppearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua
        c.saveGState()
        c.translateBy(x:2,y:(bounds.height-22)/2)
        weather(motion,light:light)
        c.restoreGState()
        if !text.isEmpty {
            let str=NSAttributedString(string:text,attributes:[.font:NSFont.monospacedDigitSystemFont(ofSize:11.5,weight:.medium),.foregroundColor:NSColor.labelColor])
            str.draw(at:NSPoint(x:34,y:round((bounds.height-str.size().height)/2)))
        }
    }
}
final class Chart:NSView {
    var points=[Double](),info="正在读取网速",value="—"
    override func draw(_ dirtyRect:NSRect){
        func write(_ s:String,_ x:Double,_ y:Double,_ size:Double,_ bold:Bool=false){
            (s as NSString).draw(at:NSPoint(x:x,y:y),withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:bold ? .semibold:.regular),.foregroundColor:bold ? NSColor.labelColor:.secondaryLabelColor])
        }
        write(info,15,112,12);write(value,14,76,26,true)
        write("最近 60 秒",15,5,11)
        let peak=points.max() ?? 0
        write("峰值  "+label(peak),126,5,11)
        let path=NSBezierPath()
        for (i,n) in points.enumerated(){
            let p=NSPoint(x:250-235*Double(points.count-1-i)/119,y:27+43*n/max(1,peak))
            if i==0 {path.move(to:p)} else {path.line(to:p)}
        }
        if !points.isEmpty {
            NSColor.systemBlue.setStroke();path.lineWidth=1.8;path.lineJoinStyle = .round;path.stroke()
            path.line(to:NSPoint(x:250,y:26));path.line(to:NSPoint(x:15,y:26));path.close()
            NSColor.systemBlue.withAlphaComponent(0.12).setFill();path.fill()
        }
    }
}
final class App:NSObject,NSApplicationDelegate {
    let monitor=NWPathMonitor()
    var online:Bool?
    var connection=Connection(),snowing=false,checking=false
    func readConnection(){
        guard !checking else{return}
        checking=true
        DispatchQueue.global(qos:.utility).async {
            let next=Connection.current()
            DispatchQueue.main.async {
                self.checking=false
                if next != self.connection {self.connection=next;self.update()}
            }
        }
    }
    var meter=RateMeter(),speed:Double?,motion=Motion()
    lazy var status=NSStatusBar.system.statusItem(withLength:100)
    let display=Display(),chart=Chart(frame:NSRect(x:0,y:0,width:266,height:142))
    var last=0.0, preview:Double?,clock:Timer?
    var digits = !UserDefaults.standard.bool(forKey:"iconOnly")
    var now:Double {ProcessInfo.processInfo.systemUptime}
    var simulation=NSMenuItem()
    func applicationDidFinishLaunching(_ note:Notification){
        guard let button=status.button else{return}
        button.addSubview(display)
        display.autoresizingMask=[.width,.height]
        resize()
        let menu=NSMenu()
        let head=NSMenuItem();head.view=chart;menu.addItem(head);menu.addItem(.separator())
        let show=menu.addItem(withTitle:"显示速度数字",action:#selector(toggle(_:)),keyEquivalent:"")
        show.state=digits ? .on:.off;show.target=self
        simulation=menu.addItem(withTitle:"演示天气变化",action:#selector(play),keyEquivalent:"")
        simulation.target=self
        menu.addItem(.separator())
        menu.addItem(withTitle:"退出雨速",action:#selector(quit),keyEquivalent:"q").target=self
        status.menu=menu
        monitor.pathUpdateHandler={ [weak self] path in
            DispatchQueue.main.async {
                guard let self else{return}
                let up=path.status == .satisfied
                if up != self.online {
                    self.online=up;self.meter=RateMeter();self.speed=nil
                    self.read(record:false)
                }
            }
        }
        monitor.start(queue:DispatchQueue(label:"rain.path"))
        last=now
        let sample=Timer(timeInterval:0.5,repeats:true){[weak self] _ in self?.read(record:true)}
        sample.tolerance=0.025
        RunLoop.main.add(sample,forMode:.common)
        read(record:false)
        NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(wake),name:NSWorkspace.didWakeNotification,object:nil)
    }
    func resize(){
        status.length=digits ? 101:34
        display.frame=status.button!.bounds
    }
    @objc func wake(){meter=RateMeter();chart.points=[];speed=nil;read(record:false)}
    @objc func toggle(_ sender:NSMenuItem){
        digits.toggle();UserDefaults.standard.set(!digits,forKey:"iconOnly")
        sender.state=digits ? .on:.off;resize();update()
    }
    @objc func play(){
        preview=preview==nil ? now:nil
        update()
    }
    func read(record:Bool){
        readConnection()
        if let data=counters() {speed=meter.sample(data,now)} else {speed=nil;meter=RateMeter()}
        if record {
            chart.points.append(online==true ? speed ?? 0:0)
            if chart.points.count>120 {chart.points.removeFirst()}
        }
        update()
    }
    var target=0.0,offline=false
    func update(){
        if let preview,now-preview>=13.5 {self.preview=nil}
        simulation.title=preview==nil ? "演示天气变化":"结束演示"
        var text="—"
        if let preview {
            (target,offline)=demo(now-preview)
            snowing=(now-preview)>=3.5 && (now-preview)<11.5
            text=offline ? "断网":label(target)
        } else {
            snowing=connection.snow
            offline=online==false;target=online==true ? speed ?? 0:0
            if offline {text="断网"} else if online==true && speed != nil {text=label(target)}
        }
        display.text=digits ? text:""
        let detail=online==nil ? "正在检查连接":(online==false ? "网络已断开":(speed==nil ? "等待网卡数据":"实时下载速度"))
        chart.info=preview==nil ? detail+" · "+connection.name:"天气演示中 · 下方为真实网速"
        chart.value=online==true ? speed.map(label) ?? "—":"—"
        chart.needsDisplay=true
        let hint=preview==nil ? "雨速 · "+connection.name+" · "+detail+"  "+chart.value:"雨速 · 演示  "+text
        status.button?.toolTip=hint;status.button?.setAccessibilityLabel(hint)
        display.needsDisplay=true
        if clock==nil {
            last=now
            let t=Timer(timeInterval:1/30.0,repeats:true){[weak self] _ in self?.frame()}
            RunLoop.main.add(t,forMode:.common);clock=t
        }
    }
    func frame(){
        let t=now
        motion.advance(min(0.12,t-last),rate:target,offline:offline,snowing:snowing)
        last=t
        display.motion=motion;display.needsDisplay=true
        if motion.sun==0 && motion.amount==0 && !offline && target==0 && motion.snow==(snowing ? 1:0) {
            clock?.invalidate();clock=nil
        }
    }
    @objc func quit(){monitor.cancel();NSApp.terminate(nil)}
}
let app=NSApplication.shared
let delegate=App()
app.setActivationPolicy(.accessory)
app.delegate=delegate
app.run()
