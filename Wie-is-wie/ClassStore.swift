//
//  ClassStore.swift
//  Faces
//
//  Created by kristof de beer on 20/04/2026.

import Vision
import SwiftUI
import Foundation
import Combine

class ClassStore: ObservableObject {
    @Published var classes: [ClassGroup] = []

    private let saveKey = "faces_classes"

    init() { load() }

    func addClass(name: String) {
        classes.append(ClassGroup(name: name))
        save()
    }

    func deleteClass(at offsets: IndexSet) {
        classes.remove(atOffsets: offsets)
        save()
    }

    func save() {
        if let data = try? JSONEncoder().encode(classes) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    func load() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode([ClassGroup].self, from: data)
        else {
            // Eerste keer opstarten — demoklas aanmaken
            createDemoClass()
            return
        }
        classes = decoded
    }

    func createDemoClass() {
        let demo = ClassGroup(name: "🎓 Demoklas")
        
        // Verwerk de onboarding_sample afbeelding
        guard let image = UIImage(named: "onboarding_sample") else {
            classes = [demo]
            save()
            return
        }
        
        // Normaliseer
        let normalized = image.normalizedImage()
        guard let cgImage = normalized.cgImage else {
            classes = [demo]
            save()
            return
        }
        
        // Detecteer gezichten en namen asynchroon
        Task {
            let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
            
            func toUIKitRect(_ bb: CGRect) -> CGRect {
                CGRect(
                    x: bb.minX * imageSize.width,
                    y: (1 - bb.maxY) * imageSize.height,
                    width: bb.width * imageSize.width,
                    height: bb.height * imageSize.height
                )
            }
            
            // Gezichten detecteren
            let faceObservations: [VNFaceObservation] = await withCheckedContinuation { continuation in
                let request = VNDetectFaceRectanglesRequest { req, _ in
                    continuation.resume(returning: req.results as? [VNFaceObservation] ?? [])
                }
                let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up)
                try? handler.perform([request])
            }
            
            // Tekst detecteren
            let textObservations: [VNRecognizedTextObservation] = await withCheckedContinuation { continuation in
                let request = VNRecognizeTextRequest { req, _ in
                    continuation.resume(returning: req.results as? [VNRecognizedTextObservation] ?? [])
                }
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = false
                let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up)
                try? handler.perform([request])
            }
            
            let faceRects = faceObservations.map { toUIKitRect($0.boundingBox) }
            
            // Tekst koppelen aan gezichten
            var faceNames: [Int: String] = [:]
            for obs in textObservations {
                guard let candidate = obs.topCandidates(1).first else { continue }
                let text = candidate.string.trimmingCharacters(in: .whitespaces)
                guard text.count > 1 else { continue }
                let textRect = toUIKitRect(obs.boundingBox)
                
                var bestIndex: Int? = nil
                var bestScore: CGFloat = .infinity
                for (i, faceRect) in faceRects.enumerated() {
                    guard faceRect.maxY < textRect.minY + faceRect.height * 0.5 else { continue }
                    let horizontalDist = abs(faceRect.midX - textRect.midX)
                    let verticalDist = textRect.minY - faceRect.maxY
                    let score = horizontalDist * 2 + verticalDist
                    if score < bestScore && horizontalDist < imageSize.width * 0.4 {
                        bestScore = score
                        bestIndex = i
                    }
                }
                if let idx = bestIndex {
                    if let existing = faceNames[idx] {
                        if text.count > existing.count { faceNames[idx] = text }
                    } else {
                        faceNames[idx] = text
                    }
                }
            }
            
            // Leerlingen aanmaken
            for (i, faceRect) in faceRects.enumerated() {
                guard let name = faceNames[i], !name.isEmpty else { continue }
                
                // Crop gezicht
                let paddingX = faceRect.width * 0.5
                let paddingTop = faceRect.height * 0.7
                let paddingBottom = faceRect.height * 0.2
                let paddedRect = CGRect(
                    x: faceRect.minX - paddingX,
                    y: faceRect.minY - paddingTop,
                    width: faceRect.width + paddingX * 2,
                    height: faceRect.height + paddingTop + paddingBottom
                )
                let clipped = paddedRect.intersection(CGRect(origin: .zero, size: normalized.size))
                
                var faceData: Data? = nil
                if let cropped = cgImage.cropping(to: clipped) {
                    faceData = UIImage(cgImage: cropped).jpegData(compressionQuality: 0.8)
                }
                
                let student = Student(name: name, faceImageData: faceData)
                demo.students.append(student)
            }
            
            await MainActor.run {
                classes = [demo]
                save()
            }
        }
    }
}
