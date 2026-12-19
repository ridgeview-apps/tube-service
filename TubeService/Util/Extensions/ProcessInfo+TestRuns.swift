import Foundation
import Shared

extension ProcessInfo {
    static var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.arguments.contains("-unit-tests")
    }

    static var isRunningUITests: Bool {
        ProcessInfo.processInfo.environment[TubeUITestLaunchConfiguration.environmentKey] != nil
    }
}
