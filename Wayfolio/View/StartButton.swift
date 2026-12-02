//
//  StartButton.swift
//  Wayfolio
//
//  Created by ZAKA on 12/2/26.
//

import SwiftUI

struct StartButton: View {
    var body: some View {
        VStack {
            Button("Start") {
                
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
    }
}

#Preview {
    StartButton()
}
