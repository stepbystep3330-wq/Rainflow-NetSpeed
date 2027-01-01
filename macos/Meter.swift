import Foundation
import Darwin
import Network

// Query the 64-bit interface byte counters, without opening any network sockets.
func counters() -> [String:UInt64]? {
    var mib:[Int32]=[CTL_NET,PF_ROUTE,0,0,NET_RT_IFLIST2,0]
    var size=0
    guard sysctl(&mib,6,nil,&size,nil,0)==0, size>0 else{return nil}
    size += 4096
    let mem=UnsafeMutableRawPointer.allocate(byteCount:size,alignment:16)
    defer {mem.deallocate()}
    guard sysctl(&mib,6,mem,&size,nil,0)==0 else{return nil}
    var result=[String:UInt64](), i=0
    while i+4<=size {
        let p=mem.advanced(by:i)
        let len=Int(p.loadUnaligned(as:UInt16.self))
        guard len>=4,i+len<=size else {return nil}
        defer {i+=len}
        guard p.load(fromByteOffset:3,as:UInt8.self)==RTM_IFINFO2,
              len>=MemoryLayout<if_msghdr2>.size else {continue}
        let hdr=p.loadUnaligned(as:if_msghdr2.self)
        var name=[CChar](repeating:0,count:Int(IFNAMSIZ))
        guard hdr.ifm_flags & IFF_UP != 0,if_indextoname(UInt32(hdr.ifm_index),&name) != nil else{continue}
        let id=String(cString:name)
        if id.hasPrefix("en") || id.hasPrefix("pdp_ip") || id.hasPrefix("ppp") {
            result[id]=hdr.ifm_data.ifi_ibytes
        }
    }
    return result
}
struct RateMeter {
    var before=[String:UInt64]()
    var last:Double?
    mutating func sample(_ values:[String:UInt64],_ now:Double)->Double? {
        defer {before=values;last=now}
        guard let last,now-last>0.05,now-last<4 else{return nil}
        var bytes=0.0,found=false
        for (name,v) in values {
            guard let old=before[name],v>=old else{continue}
            bytes+=Double(v-old);found=true
        }
        return found ? bytes/(now-last):nil
    }
}
func label(_ v:Double)->String {
    var n=max(0,v),i=0
    while n>=999.5 && i<3 {n/=1000;i+=1}
    return String(format:n<10 && i>0 ? "%.1f " : "%.0f ",n)+["B/s","KB/s","MB/s","GB/s"][i]
}
func intensity(_ v:Double)->Double {
    min(1,log1p(max(0,v)/6000)/log1p(100000000/6000))
}
struct Motion {
    var amount=0.0,sun=0.0,flow=0.0,angle=0.0,snow=0.0
    mutating func advance(_ dt:Double,rate:Double,offline:Bool,snowing:Bool=false) {
        let flakes=snowing ? 1.0:0.0
        snow+=(flakes-snow)*(1-exp(-dt/0.32))
        if abs(snow-flakes)<0.001 {snow=flakes}
        amount+=((offline ? 0:intensity(rate))-amount)*(1-exp(-dt/0.38))
        sun+=((offline ? 1.0:0.0)-sun)*(1-exp(-dt/0.36))
        if abs(sun-(offline ? 1:0))<0.001 {sun=offline ? 1:0}
        if amount<0.0005 && (offline || rate==0) {amount=0}
        flow += dt*(0.20+2.75*amount)
        angle += dt*0.19
    }
}
func demo(_ t:Double)->(Double,Bool) {
    switch t {
    case ..<1: return (0,false)
    case ..<3: return (44000,false)
    case ..<5: return (1250000,false)
    case ..<7.5: return (72000000,false)
    case ..<9: return (35000,false)
    case ..<11.5: return (0,true)
    default: return (560000,false)
    }
}
