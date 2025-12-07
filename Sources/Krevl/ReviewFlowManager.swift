import Foundation
import UIKit
import StoreKit

/// Manages the smart review flow with pre-prompt
final class ReviewFlowManager {
    
    // MARK: - Public Methods
    
    /// Show the review flow with the given configuration
    func show(config: ReviewFlowConfig, context: String?) {
        DispatchQueue.main.async {
            self.presentReviewFlow(config: config, context: context)
        }
    }
    
    // MARK: - Private Methods
    
    private func presentReviewFlow(config: ReviewFlowConfig, context: String?) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else {
            KrevlLogger.warning("Could not find view controller to present review flow")
            return
        }
        
        // Find topmost presented controller
        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        
        let alertController = UIAlertController(
            title: config.title,
            message: config.message,
            preferredStyle: .alert
        )
        
        // Positive - Love it! 😍
        alertController.addAction(UIAlertAction(
            title: config.positiveOption,
            style: .default
        ) { [weak self] _ in
            self?.handlePositive(config: config, context: context)
        })
        
        // Neutral - It's okay 😐
        alertController.addAction(UIAlertAction(
            title: config.neutralOption,
            style: .default
        ) { [weak self] _ in
            self?.handleNeutral(config: config, context: context)
        })
        
        // Negative - Not really 😞
        alertController.addAction(UIAlertAction(
            title: config.negativeOption,
            style: .default
        ) { [weak self] _ in
            self?.handleNegative(config: config, context: context)
        })
        
        // Track that we showed the review flow
        Krevl.track(event: "review_flow_shown", properties: [
            "context": context as Any
        ])
        
        // Update last prompt time
        UserDefaults.standard.set(Date(), forKey: "krevl_last_review_prompt")
        
        topVC.present(alertController, animated: true)
        
        KrevlLogger.debug("Review flow presented")
    }
    
    private func handlePositive(config: ReviewFlowConfig, context: String?) {
        Krevl.track(event: "review_flow_positive", properties: [
            "context": context as Any
        ])
        
        // Record positive satisfaction
        Krevl.trackSatisfaction(.positive, event: "review_flow_positive")
        
        switch config.onPositive {
        case .appStoreReview:
            // Small delay for better UX
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.requestAppStoreReview()
            }
        case .custom(let action):
            action()
        case .dismiss, .feedbackForm:
            break
        }
        
        KrevlLogger.info("Review flow: user selected positive")
    }
    
    private func handleNeutral(config: ReviewFlowConfig, context: String?) {
        Krevl.track(event: "review_flow_neutral", properties: [
            "context": context as Any
        ])
        
        switch config.onNeutral {
        case .dismiss:
            break // Do nothing
        case .feedbackForm(let prompt):
            showFeedbackWithPrompt(prompt, context: context)
        case .custom(let action):
            action()
        case .appStoreReview:
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.requestAppStoreReview()
            }
        }
        
        KrevlLogger.info("Review flow: user selected neutral")
    }
    
    private func handleNegative(config: ReviewFlowConfig, context: String?) {
        Krevl.track(event: "review_flow_negative", properties: [
            "context": context as Any
        ])
        
        // Record negative satisfaction
        Krevl.trackSatisfaction(.negative, event: "review_flow_negative")
        
        switch config.onNegative {
        case .dismiss:
            break
        case .feedbackForm(let prompt):
            showFeedbackWithPrompt(prompt, context: context)
        case .custom(let action):
            action()
        case .appStoreReview:
            // Unlikely but handle it
            break
        }
        
        KrevlLogger.info("Review flow: user selected negative")
    }
    
    private func showFeedbackWithPrompt(_ prompt: String, context: String?) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            InterventionManager().showFeedback(
                type: nil,
                context: context,
                metadata: ["source": "review_flow"],
                source: .review_flow,
                customPrompt: prompt
            )
        }
    }
    
    private func requestAppStoreReview() {
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            SKStoreReviewController.requestReview(in: scene)
            Krevl.track(event: "app_store_review_requested")
            KrevlLogger.info("App Store review requested")
        }
    }
}

