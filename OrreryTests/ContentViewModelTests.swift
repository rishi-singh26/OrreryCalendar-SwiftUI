//
//  ContentViewModelTests.swift
//  OrreryTests
//

import Foundation
import Testing
@testable import Orrery

@MainActor
struct ContentViewModelTests {
    @Test func effectiveAnimation_usesReducedAnimationOnlyWhenReduceMotionIsOn() {
        let viewModel = ContentViewModel()
        #expect(viewModel.effectiveAnimation(reduceMotion: false) == viewModel.animation)
        #expect(viewModel.effectiveAnimation(reduceMotion: true) == viewModel.reducedAnimation)
        #expect(viewModel.animation != viewModel.reducedAnimation)
    }

    private func startPlaying(_ viewModel: ContentViewModel) {
        viewModel.autoPlay.start(
            currentDate: { .now },
            range: { Date.distantPast...Date.distantFuture },
            apply: { _ in }
        )
    }
    
    @Test func interaction_pausesAutoPlayWhenSettingIsOn() {
        let viewModel = ContentViewModel()
        startPlaying(viewModel)
        #expect(viewModel.autoPlay.isPlaying)
        viewModel.autoPlayInteractionOccurred(behavior: .pause)
        #expect(!viewModel.autoPlay.isPlaying)
    }
    
    @Test func interaction_keepsAutoPlayWhenSettingIsOff() {
        let viewModel = ContentViewModel()
        startPlaying(viewModel)
        viewModel.autoPlayInteractionOccurred(behavior: .keepPlaying)
        #expect(viewModel.autoPlay.isPlaying)
        viewModel.autoPlay.stop()
    }
    
    @Test func interaction_isNoOpWhenNotPlaying() {
        let viewModel = ContentViewModel()
        viewModel.autoPlayInteractionOccurred(behavior: .pause)
        #expect(!viewModel.autoPlay.isPlaying)
    }
    
    @Test func pausesOnInteraction_mapsToBehavior() {
        var behavior = AutoPlayManualChangeBehavior.pause
        #expect(behavior.pausesOnInteraction)
        behavior.pausesOnInteraction = false
        #expect(behavior == .keepPlaying)
        behavior.pausesOnInteraction = true
        #expect(behavior == .pause)
    }
}
