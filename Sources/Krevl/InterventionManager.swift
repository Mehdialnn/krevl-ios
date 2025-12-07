import Foundation
import UIKit

/// Manages intervention prompts and feedback collection
final class InterventionManager {
    
    // MARK: - Public Methods
    
    /// Show an intervention prompt based on frustration level
    func showIntervention(level: FrustrationLevel, context: String?, metadata: [String: Any]?) {
        Krevl.track(event: "intervention_shown", properties: [
            "level": level.rawValue,
            "context": context as Any,
        ])
        
        DispatchQueue.main.async {
            self.presentInterventionSheet(level: level, context: context, metadata: metadata)
        }
    }
    
    /// Show a feedback form
    func showFeedback(
        type: FeedbackType?,
        context: String?,
        metadata: [String: Any]?,
        source: FeedbackSource,
        customPrompt: String? = nil
    ) {
        DispatchQueue.main.async {
            self.presentFeedbackSheet(
                type: type,
                context: context,
                metadata: metadata,
                source: source,
                customPrompt: customPrompt
            )
        }
    }
    
    // MARK: - Private Methods
    
    private func presentInterventionSheet(
        level: FrustrationLevel,
        context: String?,
        metadata: [String: Any]?
    ) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else {
            KrevlLogger.warning("Could not find view controller to present intervention")
            return
        }
        
        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        
        let title = "Having trouble?"
        let message = "We noticed something might not be working right. Would you like to tell us what happened?"
        
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        
        alert.addTextField { textField in
            textField.placeholder = "What went wrong?"
            textField.autocapitalizationType = .sentences
        }
        
        alert.addAction(UIAlertAction(title: "Send Feedback", style: .default) { [weak alert] _ in
            let text = alert?.textFields?.first?.text ?? ""
            
            Krevl.track(event: "intervention_accepted")
            Krevl.track(event: "feedback_submitted", properties: [
                "source": FeedbackSource.intervention.rawValue,
                "text": text,
                "context": context as Any,
                "frustration_level": level.rawValue,
            ])
            
            // Record negative satisfaction since user had trouble
            Krevl.trackSatisfaction(.negative, event: "intervention_feedback")
            
            KrevlLogger.info("Intervention feedback submitted")
        })
        
        alert.addAction(UIAlertAction(title: "Not Now", style: .cancel) { _ in
            Krevl.track(event: "intervention_dismissed")
            KrevlLogger.debug("Intervention dismissed")
        })
        
        topVC.present(alert, animated: true)
        
        KrevlLogger.debug("Intervention presented for level: \(level.rawValue)")
    }
    
    private func presentFeedbackSheet(
        type: FeedbackType?,
        context: String?,
        metadata: [String: Any]?,
        source: FeedbackSource,
        customPrompt: String?
    ) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else {
            KrevlLogger.warning("Could not find view controller to present feedback")
            return
        }
        
        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        
        let title = customPrompt ?? "Send Feedback"
        let message = "Help us improve your experience"
        
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        
        alert.addTextField { textField in
            textField.placeholder = "Tell us what's on your mind..."
            textField.autocapitalizationType = .sentences
        }
        
        alert.addAction(UIAlertAction(title: "Send", style: .default) { [weak alert] _ in
            let text = alert?.textFields?.first?.text ?? ""
            
            var properties: [String: Any] = [
                "source": source.rawValue,
                "text": text,
                "context": context as Any,
            ]
            
            if let type = type {
                properties["type"] = type.rawValue
            }
            
            if let metadata = metadata {
                properties["metadata"] = metadata
            }
            
            Krevl.track(event: "feedback_submitted", properties: properties)
            
            KrevlLogger.info("Feedback submitted from \(source.rawValue)")
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
            Krevl.track(event: "feedback_cancelled", properties: [
                "source": source.rawValue
            ])
        })
        
        topVC.present(alert, animated: true)
        
        KrevlLogger.debug("Feedback sheet presented")
    }
}

