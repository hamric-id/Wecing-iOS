//
//  AppLog.swift
//  wecingdata
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation
import OSLog

public enum AppLog {
    private static let subsystem = "co.hamric.wecing"

    public static let net = Logger(subsystem: subsystem, category: "network")
    public static let auth = Logger(subsystem: subsystem, category: "auth")
    public static let storage = Logger(subsystem: subsystem, category: "storage")

    @inline(__always)
    public static func debug(
        _ logger: Logger = net,
        _ message: @autoclosure () -> String
    ) {
        #if DEBUG
        let text = message()
        logger.debug("\(text, privacy: .public)")
        #endif
    }

    @inline(__always)
    public static func error(
        _ logger: Logger = net,
        _ message: @autoclosure () -> String
    ) {
        let text = message()
        logger.error("\(text, privacy: .private)")
    }
}
