import Darwin

/// Finds running Claude Code processes with the kernel's process info API, without spawning ps or lsof.
enum Processes {
    /// Claude Code processes keyed by the device number of their controlling terminal.
    static func claudeByTerminal() -> [UInt32: pid_t] {
        var result: [UInt32: pid_t] = [:]
        for pid in allPids() {
            guard let info = bsdInfo(pid), name(of: info) == "claude", info.e_tdev != UInt32.max else { continue }
            result[info.e_tdev] = pid
        }
        return result
    }

    static func workingDirectory(of pid: pid_t) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        return withUnsafeBytes(of: &info.pvi_cdir.vip_path) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
    }

    /// The device number of a terminal such as /dev/ttys004, comparable with `claudeByTerminal` keys.
    static func deviceNumber(ofTerminal path: String) -> UInt32? {
        var info = stat()
        guard stat(path, &info) == 0 else { return nil }
        return UInt32(bitPattern: info.st_rdev)
    }

    private static func allPids() -> [pid_t] {
        let capacity = Int(proc_listallpids(nil, 0)) + 64
        var pids = [pid_t](repeating: 0, count: capacity)
        let count = proc_listallpids(&pids, Int32(capacity * MemoryLayout<pid_t>.size))
        return Array(pids.prefix(Int(max(count, 0))))
    }

    private static func bsdInfo(_ pid: pid_t) -> proc_bsdinfo? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        return proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size ? info : nil
    }

    private static func name(of info: proc_bsdinfo) -> String {
        var comm = info.pbi_comm
        return withUnsafeBytes(of: &comm) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
    }
}
