import Darwin
import Foundation
import SystemConfiguration

struct Connection:Equatable {
    var vpn=false,proxy=false
    var snow:Bool {vpn || proxy}
    var name:String {
        switch (vpn,proxy) {
        case (true,true):return "VPN + 系统代理"
        case (true,false):return "VPN / 隧道"
        case (false,true):return "系统代理"
        default:return "普通网络"
        }
    }
    static func proxyOn(_ settings:[String:Any])->Bool {
        ["HTTPEnable","HTTPSEnable","SOCKSEnable","ProxyAutoConfigEnable","ProxyAutoDiscoveryEnable"].contains {
            (settings[$0] as? NSNumber)?.boolValue == true
        }
    }
    static func tunnel(_ name:String,_ address:String)->Bool {
        let a=address.lowercased()
        guard ["utun","tun","ipsec","ppp"].contains(where:{name.hasPrefix($0)}) else{return false}
        if a.contains(":") {
            return !["fe8","fe9","fea","feb","ff","::"].contains(where:{a.hasPrefix($0)})
        }
        return a.contains(".") && !a.hasPrefix("169.254.") && !a.hasPrefix("127.") && a != "0.0.0.0"
    }
    static func addressedTunnel()->Bool {
        var first:UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first)==0 else{return false}
        defer {freeifaddrs(first)}
        var cursor=first
        while let item=cursor {
            let record=item.pointee
            cursor=record.ifa_next
            guard record.ifa_flags & UInt32(IFF_UP) != 0,let addr=record.ifa_addr,
                  [AF_INET,AF_INET6].contains(Int32(addr.pointee.sa_family)) else {continue}
            var host=[CChar](repeating:0,count:Int(NI_MAXHOST))
            if getnameinfo(addr,socklen_t(addr.pointee.sa_len),&host,socklen_t(host.count),nil,0,NI_NUMERICHOST)==0,
               tunnel(String(cString:record.ifa_name),String(cString:host)){return true}
        }
        return false
    }
    static func current()->Connection {
        let proxies=SCDynamicStoreCopyProxies(nil) as? [String:Any] ?? [:]
        let active=proxyOn(proxies)
        if addressedTunnel(){return Connection(vpn:true,proxy:active)}
        let pattern=["State:/Network/Service/[^/]+/(VPN|IPSec|PPP)$"] as CFArray
        let services=SCDynamicStoreCopyMultiple(nil,nil,pattern) as? [String:Any] ?? [:]
        for key in services.keys {
            let bits=key.split(separator:"/")
            guard bits.count==5,let c=SCNetworkConnectionCreateWithServiceID(nil,String(bits[3]) as CFString,nil,nil) else {continue}
            if SCNetworkConnectionGetStatus(c) == .connected {return Connection(vpn:true,proxy:active)}
        }
        return Connection(vpn:false,proxy:active)
    }
}
