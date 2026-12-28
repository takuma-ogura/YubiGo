import Testing
@testable import YubiGoCore

@Suite struct KeyboardInputRecognizerTests {
    @Test func recognizesShortcutOnDownAndOnReleaseDuration() {
        var recognizer = KeyboardShortcutRecognizer()
        let down = KeyboardShortcutTrigger(keys: [.command, .space], triggerOnDown: true)
        let up = KeyboardShortcutTrigger(keys: [.command, .space],
                                         triggerOnDown: false,
                                         minHoldTime: 0.2,
                                         maxHoldTime: 1.0)

        _ = recognizer.update(.init(key: .command, phase: .down, time: 0), trigger: down)
        let firesOnDown = recognizer.update(.init(key: .space, phase: .down, time: 0.1), trigger: down)
        let releasesTooSoon = recognizer.update(.init(key: .space, phase: .up, time: 0.15), trigger: up)
        _ = recognizer.update(.init(key: .space, phase: .down, time: 0.3), trigger: up)
        let releasesInWindow = recognizer.update(.init(key: .space, phase: .up, time: 0.7), trigger: up)

        #expect(firesOnDown)
        #expect(!releasesTooSoon)
        #expect(releasesInWindow)
    }

    @Test func recognizesTypedAndModifierOnlyKeySequences() {
        var recognizer = KeySequenceRecognizer()
        let word = KeySequenceTrigger(keys: [.keyH, .keyE, .keyL, .keyL, .keyO],
                                      deleteTypedCharacters: 5)
        let tripleShift = KeySequenceTrigger(keys: [.shift, .shift, .shift])

        var wordPrefixes = [Bool]()
        for key in [ShortcutKey.keyH, .keyE, .keyL, .keyL] {
            wordPrefixes.append(recognizer.update(.init(key: key, phase: .down, time: 0), trigger: word))
        }
        let wordMatched = recognizer.update(.init(key: .keyO, phase: .down, time: 0.4), trigger: word)
        var shiftPrefixes = [Bool]()
        for index in 0..<2 {
            shiftPrefixes.append(recognizer.update(.init(key: .shift, phase: .down, time: Double(index)), trigger: tripleShift))
        }
        let modifierMatched = recognizer.update(.init(key: .shift, phase: .down, time: 2), trigger: tripleShift)

        #expect(wordPrefixes == [false, false, false, false])
        #expect(wordMatched)
        #expect(shiftPrefixes == [false, false])
        #expect(modifierMatched)
    }
}
