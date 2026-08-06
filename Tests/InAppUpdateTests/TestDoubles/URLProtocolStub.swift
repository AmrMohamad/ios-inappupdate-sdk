//
//  URLProtocolStub.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation

final class URLProtocolStub: URLProtocol {
    struct Stub {
        var data: Data?
        var response: URLResponse?
        var error: Error?
    }

    private static let lock = NSLock()
    private static var _stub: Stub?
    private static var _requestHandler: ((URLRequest) -> Stub)?
    private static var _requests: [URLRequest] = []

    static var requests: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return _requests
    }

    static func setStub(_ stub: Stub) {
        lock.lock()
        defer { lock.unlock() }
        _stub = stub
        _requestHandler = nil
    }

    static func setRequestHandler(_ handler: @escaping (URLRequest) -> Stub) {
        lock.lock()
        defer { lock.unlock() }
        _requestHandler = handler
        _stub = nil
    }

    static func reset() {
        lock.lock()
        defer { lock.unlock() }
        _stub = nil
        _requestHandler = nil
        _requests = []
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let stub: Stub
        Self.lock.lock()
        Self._requests.append(request)
        if let handler = Self._requestHandler {
            stub = handler(request)
        } else if let configured = Self._stub {
            stub = configured
        } else {
            Self.lock.unlock()
            client?.urlProtocol(
                self,
                didFailWithError: NSError(
                    domain: "URLProtocolStub",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "No stub configured"]
                )
            )
            return
        }
        Self.lock.unlock()

        if let error = stub.error {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }

        if let response = stub.response {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        }

        if let data = stub.data {
            client?.urlProtocol(self, didLoad: data)
        }

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

enum URLProtocolStubSession {
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}
