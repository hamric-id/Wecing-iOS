//
//  AvatarImageView.swift
//  wecing
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import SwiftUI
import Kingfisher

struct AvatarImageView: View {
    let url: URL?
    let size: CGFloat

    var body: some View {
        KFImage(url)
            .placeholder {
                Circle()
                    .fill(.quaternary)
                    .overlay {
                        Image(systemName: "person.fill")
                            .foregroundStyle(.secondary)
                    }
            }
            .retry(maxCount: 2, interval: .seconds(1))
            .cacheOriginalImage()
            .downsampling(size: CGSize(width: size * 2, height: size * 2))
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
    }
}
