// antigravity-zh-mac 后台代理
// 只监听系统的“App 已启动”通知：Antigravity 被打开时把汉化注入进去。
// 它不会启动、重启或关闭 Antigravity，平时不占用 CPU。
import AppKit

let bundleID = "com.google.antigravity"
let home = FileManager.default.homeDirectoryForCurrentUser.path
let injector = home + "/.antigravity-zh/inject.mjs"

func inject(_ app: NSRunningApplication) {
    // 用 Antigravity 自带的 Node 运行时执行注入脚本，不依赖系统里另装 Node.js
    guard let exe = app.executableURL else { return }
    let p = Process()
    p.executableURL = exe
    p.arguments = [injector, String(app.processIdentifier)]
    var env = ProcessInfo.processInfo.environment
    env["ELECTRON_RUN_AS_NODE"] = "1"
    p.environment = env
    try? p.run()
}

func schedule(_ app: NSRunningApplication) {
    guard app.bundleIdentifier == bundleID, app.activationPolicy == .regular else { return }
    // 等主进程初始化完成再发信号
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
        if !app.isTerminated { inject(app) }
    }
}

NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
) { n in
    if let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication { schedule(app) }
}
// 代理启动（登录）时已经在运行的 Antigravity 也补上
for app in NSWorkspace.shared.runningApplications { schedule(app) }
RunLoop.main.run()
