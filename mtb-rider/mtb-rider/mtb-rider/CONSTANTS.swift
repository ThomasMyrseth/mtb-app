//
//  CONSTANTS.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 07/02/2026.
//
/// http://10.0.0.11:8080
 /// https://mtb-rider-server-165012395286.europe-north1.run.app
public enum Constants {
    #if DEBUG
    public static let BASEURL = "http://172.21.220.57:8080"
    #else
    public static let BASEURL = "https://mtb-rider-server-165012395286.europe-north1.run.app"
    #endif
}
