import Testing
@testable import YubiGoCore

@Suite struct GenericDeviceServiceTests {
    @Test func buildsGenericDeviceVariables() {
        #expect(GenericDeviceService.variables(for: GenericDeviceEvent(
            deviceName: "Surface Dial 2",
            command: "rotateRight",
            values: ["pressed": "true"]
        )) == [
            "BTTGenericDeviceName": "Surface Dial 2",
            "BTTGenericDeviceCommand": "rotateRight",
            "BTTGenericDevice_pressed": "true",
        ])
    }

    @Test func buildsEventFromHIDReportBytes() {
        let event = GenericDeviceService.event(
            deviceName: "Foot Pedal",
            reportID: 2,
            bytes: [0x01, 0x00, 0xFF]
        )

        #expect(event == GenericDeviceEvent(
            deviceName: "Foot Pedal",
            command: "report-2:0100ff",
            values: [
                "reportID": "2",
                "hex": "0100ff",
                "byte0": "1",
                "byte1": "0",
                "byte2": "255",
            ]
        ))
    }

    @Test func sanitizesGenericDeviceVariableNames() {
        #expect(GenericDeviceService.variables(for: GenericDeviceEvent(
            deviceName: "Pad",
            values: ["usage page": "12", "button-1": "down"]
        )) == [
            "BTTGenericDeviceName": "Pad",
            "BTTGenericDevice_usage_page": "12",
            "BTTGenericDevice_button_1": "down",
        ])
    }

    @Test func analyzesRawReportWithJavaScriptObjectResult() {
        let raw = GenericDeviceService.event(deviceName: "Surface Dial",
                                             reportID: 1,
                                             bytes: [0, 1])
        let analyzed = GenericDeviceService.analyzedEvent(
            raw,
            script: """
            ({
              command: raw.byte1 === "1" ? "rotateRight" : "rotateLeft",
              values: { pressed: raw.byte0 === "1", amount: String(bytes[1]) }
            })
            """
        )

        #expect(analyzed == GenericDeviceEvent(
            deviceName: "Surface Dial",
            command: "rotateRight",
            values: [
                "reportID": "1",
                "hex": "0001",
                "byte0": "0",
                "byte1": "1",
                "pressed": "false",
                "amount": "1",
            ]
        ))
    }

    @Test func analyzesRawReportWithJavaScriptStringResult() {
        let raw = GenericDeviceService.event(deviceName: "Pedal", reportID: 3, bytes: [1])
        let analyzed = GenericDeviceService.analyzedEvent(raw, script: "raw.byte0 === '1' ? 'down' : null")

        #expect(analyzed?.command == "down")
        #expect(analyzed?.values["byte0"] == "1")
    }

    @Test func excludesDisabledAnalyzersBeforeEvaluation() {
        var rule = GestureRule(
            appName: "Global", appBundleID: "BT.G", gesture: .genericDeviceAnalyzer, action: .appSwitcher,
            configuration: .init(genericDeviceTrigger: .init(analyzerScript: "disabled")), isEnabled: false)
        var profile = GestureProfile(rules: [rule])
        rule.isEnabled = true
        rule.configuration?.genericDeviceTrigger?.analyzerScript = "enabled"
        profile.rules.append(rule)
        #expect(GenericDeviceService.enabledTriggers(in: profile).compactMap(\.analyzerScript) == ["enabled"])
    }
}

extension GenericDeviceServiceTests {
    @MainActor @Test func ignoresReportsAfterLastRuleIsDisabled() {
        let service = GenericDeviceService.shared
        service.start(profile: .init())
        service.handleRaw(deviceName: "unconfigured", reportID: 1, bytes: [1])
        #expect(VariableTriggerService.shared.stringVariable("BTTGenericDeviceName") == nil)
    }
}
