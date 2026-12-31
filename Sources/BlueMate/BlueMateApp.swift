import SwiftUI
import AppKit
import ServiceManagement

@main
enum BlueMateMain {
    static func main() {
        if CommandLine.arguments.contains("--enable-login-item") {
            do {
                try LoginAction.setEnabled(true)
                print("loginItem=\(SMAppService.mainApp.status.rawValue)")
                exit(SMAppService.mainApp.status == .enabled ? 0 : 1)
            } catch {
                print(error.localizedDescription)
                exit(1)
            }
        }
        if CommandLine.arguments.contains("--selftest") {
            let result = BluetoothService.scanSync()
            print("loginItem=\(SMAppService.mainApp.status.rawValue) powered=\(result.powered) devices=\(result.devices.count) error=\(result.errorMessage ?? "-") sysIconVisible=\(BluetoothService.systemBluetoothIconVisibleSync())")
            for device in result.devices {
                print("- \(device.name) [\(device.address)] connected=\(device.connected) type=\(device.minorType ?? "-") services=\(device.services.joined(separator: ",")) a2dp=\(device.hasA2DP) audio=\(device.isAudioDevice) warn=\(device.a2dpMissingWarning)")
            }
            exit(0)
        }

        if CommandLine.arguments.contains("--check-update") {
            Task {
                do {
                    let release = try await GitHubUpdate.latestRelease()
                    let current = GitHubUpdate.currentVersion
                    if let package = try release.download(after: current, arm: GitHubUpdate.isAppleSilicon) {
                        print("update=available current=\(current) latest=\(release.tagName) url=\(package.url.absoluteString)")
                    } else {
                        print("update=latest current=\(current) latest=\(release.tagName)")
                    }
                    fflush(stdout)
                    exit(0)
                } catch {
                    print("update=error \(error.localizedDescription)")
                    fflush(stdout)
                    exit(1)
                }
            }
            dispatchMain()
        }

        if let index = CommandLine.arguments.firstIndex(of: "--render-icon"),
           index + 1 < CommandLine.arguments.count {
            let path = CommandLine.arguments[index + 1]
            guard let data = BlueMateIcon.appIconPNGData(size: 1024) else {
                print("FAIL --render-icon: unable to render")
                exit(1)
            }
            do {
                try data.write(to: URL(fileURLWithPath: path))
                print("icon=\(path)")
                exit(0)
            } catch {
                print("FAIL --render-icon: \(error.localizedDescription)")
                exit(1)
            }
        }

        if let index = CommandLine.arguments.firstIndex(of: "--action"), index + 2 < CommandLine.arguments.count {
            let action = CommandLine.arguments[index + 1]
            let address = CommandLine.arguments[index + 2].uppercased()
            do {
                try BluetoothService.setConnection(address: address, connect: action == "connect")
                print("OK \(action) \(address)")
                exit(0)
            } catch {
                print("FAIL \(action) \(address): \(error.localizedDescription)")
                exit(1)
            }
        }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
