//
//  ItunesLookupRequest.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 10/06/2025.
//

import Foundation

struct ItunesLookupRequest {
    let appStoreID: String

    func makeURLRequest() throws -> URLRequest {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "itunes.apple.com"
        components.path = "/lookup"
        components.queryItems = [
            URLQueryItem(name: "id", value: appStoreID)
        ]

        guard let url = components.url else {
            throw InAppUpdateError.invalidURL
        }

        return URLRequest(url: url)
    }
}
