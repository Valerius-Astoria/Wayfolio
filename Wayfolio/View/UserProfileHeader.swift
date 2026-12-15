//
//  UserProfileHeader.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import SwiftUI
import PhotosUI

/// Avatar, nickname, and motto shown at the top of `UserView`.
///
/// With `onAuth`, the names give way to a Sign Up / Log In link, for a user who isn't signed in.
struct UserProfileHeader: View {
    @Bindable var user: User
    var isEditing: Bool
    @Binding var selectedPhoto: PhotosPickerItem?
    var onAuth: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                ZStack {
                    if let data = user.avatar, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 72, height: 72)
                            .clipShape(Circle())
                            .accessibilityHidden(true)
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 72, height: 72)
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }

                    if isEditing {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.black.opacity(0.6), .white.opacity(0.4))
                    }
                }
            }
            .buttonStyle(.plain)
            .allowsHitTesting(isEditing)
            .accessibilityLabel("Avatar")

            if let onAuth {
                Button("Sign Up / Log In", action: onAuth)
                    .font(.title3.weight(.semibold))
                    // Borderless, so only the text is tappable and not the whole row.
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("auth.open")
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(user.nickname)
                        .font(.title2.bold())
                    if let motto = user.motto, !motto.isEmpty {
                        Text(motto)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    }
}
