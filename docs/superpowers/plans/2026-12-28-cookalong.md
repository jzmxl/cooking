# Cookalong Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** An iPhone app that turns a saved cooking video into a cook-along recipe, entirely on the phone.

**Architecture:** `Engine/` is a pure Swift package that turns timed words into a `Recipe`. `App/` reads the video with Apple's Speech and Vision frameworks and shows the result. GitHub's Macs build an unsigned .ipa.

**Tech Stack:** Swift, SwiftUI, AVFoundation, Speech, Vision, XcodeGen, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-28-cookalong-design.md`

## Global Constraints
- iOS 26.0 or later. No network calls, no third-party packages, no language model.
- Never invent an amount; flag it instead.
- Priority: caption, then screen text, then speech.
- The Mac minutes are limited (private repo), so everything that can be tested on Linux is.

## Review Focus
1. Speech with no punctuation: still splits into separate steps.
2. Burned-in subtitles that repeat the speech: not counted twice.
3. A caption squashed on one line with no bullets: ingredients still separate.
4. A video with no recipe in it (music only, chat only): empty recipe with a plain message, no crash.
5. The TikTok watermark and @username: never become ingredients or the title.

### Task 1: Engine
**Files:** `Engine/Package.swift`, `Engine/Sources/RecipeEngine/{Model,Words,Amounts,Foods,Speech,Caption,Screen,RecipeEngine}.swift`, `Engine/Tests/RecipeEngineTests/*.swift`
**Produces:** `RecipeEngine.read(_ notes: VideoNotes) -> Recipe`; `VideoNotes(speech: [TimedText], screen: [ScreenFrame], caption: String)`; `Recipe`, `Ingredient`, `Step`, `StepTimer` (all `Codable, Sendable, Identifiable`).
- [ ] Tests for amounts, foods, steps, captions, screen text and each Review Focus line
- [ ] Implement until `swift test` passes; commit

### Task 2: App
**Files:** `App/project.yml`, `App/Sources/*.swift`, `App/Resources/Assets.xcassets`
**Consumes:** Task 1's interface.
**Produces:** `VideoReader.read(url:caption:progress:) async throws -> (Recipe, Data?)`, launch flags `-demo <screen>` for pictures.
- [ ] Import (Photos, Files), caption, progress, list, recipe, edit, cook-along, timers; commit

### Task 3: Build and test on a Mac
**Files:** `.github/workflows/build.yml`, `Tools/make_test_video.sh`
- [ ] Engine tests, made-up spoken and on-screen video read end to end, screenshots, unsigned .ipa in a release
- [ ] Look at every screenshot; check the .ipa's contents
