//
//  Condition.swift
//  Wayfolio
//
//  Created by ZAKA on 11/20/26.
//

import Foundation
import SwiftUI
import Vision
import MapKit

// Each kind of condition is its own type, so a clue or waypoint can hold at most one of each,
// and each check only takes the input it needs.

/// Met when the user is within `radius` meters of a coordinate.
nonisolated struct LocationCondition: Checkable, Codable, Hashable {
    var latitude: Double
    var longitude: Double
    var radius: Double
    var isChecked = false
    var guide = String(appLocalized: "Move within the check-in radius.")

    static var label: IconLabel { IconLabel(name: String(appLocalized: "location"), icon: "mappin.circle", color: .orange) }

    var unmetMessage: String { String(appLocalized: "You are not close enough to check in yet.") }

    /// Gets the user's current location and compares its distance to the target with `radius`.
    ///
    /// - Throws: `ConditionFailure` if the user's location isn't available or the user is too far away.
    mutating func check() async throws {
        isChecked = false
        let userLocation: CLLocation
        do {
            userLocation = try await LocationTracker.currentLocation()
        } catch let error as LocationError {
            throw ConditionFailure(error.message)
        } catch {
            throw ConditionFailure(String(appLocalized: "Your location could not be determined. Try again."))
        }

        let distance = userLocation.distance(from: CLLocation(latitude: latitude, longitude: longitude))

        guard distance <= radius else {
            throw ConditionFailure(String(appLocalized: "You are about \(Int(distance.rounded())) m away. Check-in requires you to be within \(Int(radius.rounded())) m."))
        }
        isChecked = true
    }
}

/// Met when the user's photo looks similar to a reference photo.
nonisolated struct PhotoCondition: Checkable, Codable, Hashable {
    var name: String
    /// JPEG data.
    var reference: Data
    /// The maximum Vision feature-print distance that counts as similar. Lower means stricter.
    var threshold: Float = 0.5
    var isChecked = false

    static var label: IconLabel { IconLabel(name: String(appLocalized: "photo"), icon: "photo", color: .orange) }

    var unmetMessage: String { String(appLocalized: "Take a photo first.") }

    /// - Returns: `nil` if `image` can't be compressed.
    init(name: String, data: Data, threshold: Float) {
        self.name = name
        self.reference = data
        self.threshold = threshold
    }

    init?(name: String, reference image: UIImage, threshold: Float = 0.5) {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        self.name = name
        self.reference = data
        self.threshold = threshold
    }

    var referenceImage: UIImage? { UIImage(data: reference) }

    /// Compares `photo` with `reference` using Vision feature prints.
    ///
    /// - Throws: `ConditionFailure` if the photo isn't similar enough or can't be analyzed.
    mutating func check(photo: UIImage?) throws {
        isChecked = false
        guard let photo else { throw ConditionFailure(String(appLocalized: "Take a photo before checking this clue.")) }
        guard let referenceCG = referenceImage?.cgImage else {
            throw ConditionFailure(String(appLocalized: "The reference photo is missing, so this clue cannot be checked."))
        }
        guard let photoCG = photo.cgImage else {
            throw ConditionFailure(String(appLocalized: "The photo could not be read. Take it again."))
        }
        
        func featurePrint(for cgImage: CGImage) throws -> VNFeaturePrintObservation {
            let request = VNGenerateImageFeaturePrintRequest()
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            guard let result = request.results?.first else { throw ConditionFailure(String(appLocalized: "The photos could not be compared. Try another photo.")) }
            return result
        }
        
        var distance: Float = 0
        do {
            try featurePrint(for: referenceCG).computeDistance(&distance, to: featurePrint(for: photoCG))
        } catch let failure as ConditionFailure {
            throw failure
        } catch {
            throw ConditionFailure(String(appLocalized: "The photos could not be compared. Try another photo."))
        }
        
        guard distance < threshold else {
            throw ConditionFailure(String(appLocalized: "This photo does not match the reference closely enough. Try again from the place described in the clue."))
        }
        isChecked = true
    }
}

/// Met when the user types the answer to a question.
nonisolated struct QuestionCondition: Checkable, Codable, Hashable {
    var question: String
    /// Case and surrounding whitespace are ignored when checking.
    var answer: String
    /// The user's latest attempt, kept so it can be shown again. Optional so data saved before it existed still decodes.
    var response: String?
    var isChecked = false
    var hint: String
    var threshhold = 5

    static var label: IconLabel { IconLabel(name: String(appLocalized: "question"), icon: "pencil.circle", color: .orange) }

    /// Whether both the prompt and the expected answer have text.
    var isFilled: Bool {
        !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Message to show when the clue is checked but this question isn't solved yet.
    func unmetMessage(for attempt: String) -> String {
        attempt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? String(appLocalized: "Enter an answer before checking this clue.")
            : String(appLocalized: "That answer is not correct. Check the hint and try again.")
    }

    /// Stores `attempt` as `response`, then compares it with `answer`.
    ///
    /// - Throws: `ConditionFailure` if `attempt` is empty or wrong.
    mutating func check(answer attempt: String?) throws {
        response = attempt
        isChecked = false
        let attempt = attempt?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !attempt.isEmpty else {
            throw ConditionFailure(String(appLocalized: "Enter an answer before checking this clue."))
        }

        let answer = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !answer.isEmpty else {
            throw ConditionFailure(String(appLocalized: "This question does not have an answer yet, so it cannot be checked."))
        }
        guard attempt.caseInsensitiveCompare(answer) == .orderedSame else {
            throw ConditionFailure(String(appLocalized: "That answer is not correct. Check the hint and try again."))
        }
        isChecked = true
    }
}

/// Why a condition isn't met, in a form that can be shown to the user.
nonisolated struct ConditionFailure: LocalizedError {
    let message: String

    init(_ message: String) { self.message = message }

    var errorDescription: String? { message }
}

nonisolated protocol Checkable {
    var isChecked: Bool { get }
}
