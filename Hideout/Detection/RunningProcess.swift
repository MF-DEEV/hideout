import Darwin
import Foundation

/// A process from the kernel's process table. Arguments are only read for the
/// process names a signature asks about.
struct RunningProcess: Codable, Equatable, Sendable {
    var pid: Int32
    var name: String
    var path: String?
    var arguments: [String] = []

    enum CodingKeys: String, CodingKey { case pid, name, path, arguments }

    init(pid: Int32, name: String, path: String? = nil, arguments: [String] = []) {
        self.pid = pid
        self.name = name
        self.path = path
        self.arguments = arguments
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pid = try c.decode(Int32.self, forKey: .pid)
        name = try c.decode(String.self, forKey: .name)
        path = try c.decodeIfPresent(String.self, forKey: .path)
        arguments = try c.decodeIfPresent([String].self, forKey: .arguments) ?? []
    }
}

enum ProcessList {
    /// Every process the user can see. `argumentsFor` names the processes whose
    /// arguments are read (with `KERN_PROCARGS2`, which works for the user's own processes).
    static func snapshot(argumentsFor names: Set<String>) -> [RunningProcess] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) + 64)
        let filled = pids.withUnsafeMutableBufferPointer { buffer in
            proc_listallpids(buffer.baseAddress, Int32(buffer.count * MemoryLayout<pid_t>.size))
        }
        guard filled > 0 else { return [] }
        var result: [RunningProcess] = []
        result.reserveCapacity(Int(filled))
        var nameBuffer = [CChar](repeating: 0, count: 256)
        for pid in pids.prefix(Int(filled)) where pid > 0 {
            let length = proc_name(pid, &nameBuffer, UInt32(nameBuffer.count))
            guard length > 0 else { continue }
            let name = String(cString: nameBuffer)
            var process = RunningProcess(pid: pid, name: name)
            if names.contains(name) {
                process.arguments = arguments(of: pid)
            }
            result.append(process)
        }
        return result
    }

    /// The process's argv, or an empty array when the kernel won't say.
    static func arguments(of pid: pid_t) -> [String] {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > MemoryLayout<Int32>.size else { return [] }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0 else { return [] }
        return parseProcArgs(Array(buffer.prefix(size)))
    }

    /// Parses a `KERN_PROCARGS2` buffer: argc, the executable path, padding, then argc strings.
    static func parseProcArgs(_ buffer: [UInt8]) -> [String] {
        let intSize = MemoryLayout<Int32>.size
        guard buffer.count > intSize else { return [] }
        let argc = buffer.prefix(intSize).withUnsafeBytes { Int($0.loadUnaligned(as: Int32.self)) }
        guard argc > 0 else { return [] }
        var index = intSize
        while index < buffer.count, buffer[index] != 0 { index += 1 }
        while index < buffer.count, buffer[index] == 0 { index += 1 }
        var arguments: [String] = []
        while arguments.count < argc, index < buffer.count {
            let start = index
            while index < buffer.count, buffer[index] != 0 { index += 1 }
            arguments.append(String(decoding: buffer[start..<index], as: UTF8.self))
            index += 1
        }
        return arguments
    }
}
