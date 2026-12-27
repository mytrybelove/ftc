//
//  ViewController.swift
//  MTC-tool
//
//  Created by Дмитрий Белов on 12/06/2018.
//  Copyright © 2018-2026 Dmitry Belov
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 3 of the License, or
//  (at your option) any later version.
//

import Cocoa

final class LinkButton: NSButton {
    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .pointingHand)
    }
}

class ViewController: NSViewController, NSTextFieldDelegate {
    
    var T, DHT, E, E1, C, SHBG, CBG, A: ChemObj!
    var cft0, cft1, cft2, cft3: ChemObj!
    var Calc: TCalc!
    var MyChems: [ChemObj]!
    var MyMoleFields: [NSTextField]!
    var MyGramFields: [NSTextField]!
    var MySteps: [NSStepper]!
    private var updatingFields = false
    private var isFemale = false
    
    @IBOutlet weak var SexSwitch: NSSegmentedControl!
    
    @IBOutlet weak var Tt: NSTextField!
    @IBOutlet weak var DHTt: NSTextField!
    @IBOutlet weak var Et: NSTextField!
    @IBOutlet weak var E1t: NSTextField!
    @IBOutlet weak var Ct: NSTextField!
    @IBOutlet weak var SHBGt: NSTextField!
    @IBOutlet weak var CBGt: NSTextField!
    @IBOutlet weak var At: NSTextField!
    
    @IBOutlet weak var Tg: NSTextField!
    @IBOutlet weak var DHTg: NSTextField!
    @IBOutlet weak var Eg: NSTextField!
    @IBOutlet weak var E1g: NSTextField!
    @IBOutlet weak var Cg: NSTextField!
    @IBOutlet weak var SHBGg: NSTextField!
    @IBOutlet weak var CBGg: NSTextField!
    @IBOutlet weak var Ag: NSTextField!
    
    @IBOutlet weak var Ts: NSStepper!
    @IBOutlet weak var DHTs: NSStepper!
    @IBOutlet weak var Es: NSStepper!
    @IBOutlet weak var E1s: NSStepper!
    @IBOutlet weak var Cs: NSStepper!
    @IBOutlet weak var Gs: NSStepper!
    @IBOutlet weak var CBGs: NSStepper!
    @IBOutlet weak var As: NSStepper!
    
    @IBAction func StepIt(_ sender: NSStepper) {
        let chem = self.MyChems[sender.tag]
        self.updatingFields = true
        chem.Step(sender)
        self.updatingFields = false
        self.SyncResultUnits()
        Calculate()
    }
    
    @IBAction func iT(_ sender: NSTextField) {
        ApplyInput(sender, mole: true)
    }

    @IBAction func iG(_ sender: NSTextField) {
        ApplyInput(sender, mole: false)
    }
    
    @IBAction func SexChanged(_ sender: NSSegmentedControl) {
        self.isFemale = sender.selectedSegment == 1
        ApplySexProfile(loadDefaults: true)
    }

    func controlTextDidChange(_ obj: Notification) {
        HandleFieldChange(obj.object as? NSTextField)
    }

    @objc private func FieldTextDidChange(_ note: Notification) {
        HandleFieldChange(note.object as? NSTextField)
    }

    private func HandleFieldChange(_ field: NSTextField?) {
        guard !self.updatingFields, let field = field else { return }
        if self.MyMoleFields.contains(where: { $0 === field }) {
            ApplyInput(field, mole: true)
        } else if self.MyGramFields.contains(where: { $0 === field }) {
            ApplyInput(field, mole: false)
        }
    }

    private func ApplyInput(_ field: NSTextField, mole: Bool) {
        let chem = self.MyChems[field.tag]
        chem.Bind(mole: self.MyMoleFields[field.tag], gram: self.MyGramFields[field.tag])
        chem.IsMole = mole
        self.updatingFields = true
        chem.Set(field)
        self.updatingFields = false
        SetStepper(self.MySteps[field.tag], chem)
        self.SyncResultUnits()
        Calculate()
    }

    private func SyncResultUnits() {
        let mole = self.T.IsMole
        self.cft0.IsMole = mole
        self.cft1.IsMole = mole
        self.cft2.IsMole = mole
        self.cft3.IsMole = mole
    }

    func SetStepper(_ stp: NSStepper, _ ch: ChemObj) {
        var converter: Float = 1
        if !ch.IsMole { converter = ch.Converter }
        stp.floatValue = ch.DisplayValue()
        stp.minValue = 0.01 * Double(ch.Lower * converter)
        stp.maxValue = 10 * Double(ch.Upper * converter)
        stp.increment = 0.02 * Double((ch.Lower + ch.Upper) * converter)
        stp.isEnabled = ch.IsValid
    }
    
    private func ApplySexProfile(loadDefaults: Bool) {
        let ranges = self.isFemale ? Self.femaleRanges : Self.maleRanges
        for i in 0..<self.MyChems.count {
            self.MyChems[i].SetRange(lower: ranges[i].0, upper: ranges[i].1)
            SetStepper(self.MySteps[i], self.MyChems[i])
        }
        let fT = self.isFemale ? Self.femaleFreeT : Self.maleFreeT
        for result in [self.cft0, self.cft1, self.cft2, self.cft3] {
            result?.SetRange(lower: fT.0, upper: fT.1)
        }
        if loadDefaults {
            FillDefaults()
        } else {
            RecolorInputs()
            Calculate()
        }
        self.view.window?.title = self.isFemale ? "Калькулятор свободного тестостерона · женский профиль" : "Калькулятор свободного тестостерона · мужской профиль"
    }
    
    private func RecolorInputs() {
        for chem in self.MyChems {
            chem.MoleTxt?.textColor = chem.State()
            chem.GramTxt?.textColor = chem.State()
        }
    }
    
    private func FillDefaults() {
        let defaults = self.isFemale ? Self.femaleDefaults : Self.maleDefaults
        for i in 0..<self.MyChems.count {
            let chem = self.MyChems[i]
            self.updatingFields = true
            if chem.IsMole {
                self.MyMoleFields[i].stringValue = defaults[i]
                chem.Set(self.MyMoleFields[i])
            } else {
                self.MyGramFields[i].stringValue = defaults[i]
                chem.Set(self.MyGramFields[i])
            }
            self.updatingFields = false
            SetStepper(self.MySteps[i], chem)
        }
        self.SyncResultUnits()
        Calculate()
    }
    
    // Male ranges keep the current calculator / .NET intervals.
    // Female ranges are adult starting flags and stay lab-dependent.
    private static let maleRanges: [(Float, Float)] = [
        (12.1, 33),          // T nmol/L
        (0.34, 2.48),        // DHT nmol/L
        (70, 300),           // E2 pmol/L
        (33, 130),           // E1 pmol/L
        (165, 635),          // cortisol nmol/L
        (11, 60),            // SHBG nmol/L
        (365.385, 865.385),  // CBG nmol/L from 19-45 µg/ml
        (565217, 768116)     // albumin nmol/L from 39-53 g/L
    ]
    private static let femaleRanges: [(Float, Float)] = [
        (0.5, 1.9),
        (0.14, 0.76),
        (70, 1100),
        (111, 592),
        (165, 635),
        (20, 180),
        (596.154, 1026.923),
        (507246, 724638)
    ]
    private static let maleFreeT: (Float, Float) = (0.160, 0.850)
    private static let femaleFreeT: (Float, Float) = (0.003, 0.033)
    private static let maleDefaults = ["21", "1.72", "81", "111", "373", "30", "40", "43"]
    private static let femaleDefaults = ["1.2", "0.35", "180", "185", "373", "60", "42", "43"]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.T = ChemObj(Unit:["нмоль/л", "нг/мл"], Converter:0.28842, Value:21, Lower: 12.1, Upper:33)
        self.DHT = ChemObj(Unit:["нмоль/л", "нг/мл"], Converter:0.29044, Value:1.72, Lower: 0.34, Upper:2.48)
        self.E = ChemObj(Unit:["пмоль/л", "пг/мл"], Converter:0.272, Value:81, Lower: 70, Upper:300)
        self.E1 = ChemObj(Unit:["пмоль/л", "пг/мл"], Converter:0.270366, Value:111, Lower: 33, Upper:130)
        self.C = ChemObj(Unit:["нмоль/л", "нг/мл"], Converter:0.36246, Value:373, Lower: 165, Upper:635)
        self.SHBG = ChemObj(Unit:["нмоль/л", "мкг/мл"], Converter:0.095, Value:30, Lower: 11, Upper:60)
        self.CBG = ChemObj(Unit:["нмоль/л", "мкг/мл"], Converter:0.052, Value:769, Lower: 365.385, Upper:865.385)
        self.A = ChemObj(Unit:["нмоль/л", "г/л"], Converter:0.000069, Value:623188, Lower: 565217, Upper:768116)
        self.A.IsMole = false
        self.CBG.IsMole = false
        self.Calc = TCalc(T:self.T, A:self.A, E:self.E, S:self.SHBG, C:self.C, DHT:self.DHT, E1:self.E1, CBG:self.CBG)
        
        self.MyChems = [self.T, self.DHT, self.E, self.E1, self.C, self.SHBG, self.CBG, self.A]
        self.MyMoleFields = [self.Tt, self.DHTt, self.Et, self.E1t, self.Ct, self.SHBGt, self.CBGt, self.At]
        self.MyGramFields = [self.Tg, self.DHTg, self.Eg, self.E1g, self.Cg, self.SHBGg, self.CBGg, self.Ag]
        self.MySteps = [self.Ts, self.DHTs, self.Es, self.E1s, self.Cs, self.Gs, self.CBGs, self.As]

        self.cft0 = ChemObj(Unit:["нмоль/л", "нг/мл"], Converter:0.28842, Value:0, Lower: 0.160, Upper:0.850)
        self.cft1 = ChemObj(Unit:["нмоль/л", "нг/мл"], Converter:0.28842, Value:0, Lower: 0.160, Upper:0.850)
        self.cft2 = ChemObj(Unit:["нмоль/л", "нг/мл"], Converter:0.28842, Value:0, Lower: 0.160, Upper:0.850)
        self.cft3 = ChemObj(Unit:["нмоль/л", "нг/мл"], Converter:0.28842, Value:0, Lower: 0.160, Upper:0.850)

        for i in 0..<self.MyChems.count {
            let chem = self.MyChems[i]
            chem.Bind(mole: self.MyMoleFields[i], gram: self.MyGramFields[i])
            self.MyMoleFields[i].delegate = self
            self.MyGramFields[i].delegate = self
            NotificationCenter.default.addObserver(self, selector: #selector(FieldTextDidChange(_:)), name: NSControl.textDidChangeNotification, object: self.MyMoleFields[i])
            NotificationCenter.default.addObserver(self, selector: #selector(FieldTextDidChange(_:)), name: NSControl.textDidChangeNotification, object: self.MyGramFields[i])
        }
        self.SexSwitch.selectedSegment = 0
        self.isFemale = false
        StyleReferenceLinks()
        ApplySexProfile(loadDefaults: true)
    }

    private static let referenceLinks: [Selector: String] = [
        #selector(Link1(_:)): "https://doi.org/10.1210/jcem.84.10.6079",
        #selector(Link2(_:)): "https://doi.org/10.1016/0022-4731(82)90038-3",
        #selector(Link3(_:)): "https://doi.org/10.1016/S0009-9120(03)00076-6",
        #selector(Link4(_:)): "https://doi.org/10.1016/j.steroids.2009.01.008"
    ]

    private func StyleReferenceLinks() {
        for case let button as NSButton in self.view.subviews {
            guard let action = button.action, let url = Self.referenceLinks[action] else { continue }
            button.isBordered = false
            button.toolTip = url
            let title = NSMutableAttributedString(string: button.title)
            title.addAttributes([
                .foregroundColor: NSColor.linkColor,
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .font: NSFont.systemFont(ofSize: 9)
            ], range: NSRange(location: 0, length: title.length))
            button.attributedTitle = title
        }
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        ApplySexProfile(loadDefaults: false)
    }

    override var representedObject: Any? {
        didSet {
        }
    }
    
    @IBOutlet weak var fT0: NSTextField!
    @IBOutlet weak var fTp0: NSTextField!
    @IBOutlet weak var fT1: NSTextField!
    @IBOutlet weak var fTp1: NSTextField!
    @IBOutlet weak var fT2: NSTextField!
    @IBOutlet weak var fTp2: NSTextField!
    @IBOutlet weak var fT3: NSTextField!
    @IBOutlet weak var fTp3: NSTextField!
    
    @IBAction func Link1(_ sender: NSButton) { OpenReference(sender) }
    @IBAction func Link2(_ sender: NSButton) { OpenReference(sender) }
    @IBAction func Link3(_ sender: NSButton) { OpenReference(sender) }
    @IBAction func Link4(_ sender: NSButton) { OpenReference(sender) }

    private func OpenReference(_ sender: NSButton) {
        guard let action = sender.action, let url = Self.referenceLinks[action] else { return }
        openURL(url)
    }

    private func openURL(_ string: String) {
        guard let url = URL(string: string) else { return }
        NSWorkspace.shared.open(url)
    }
    
    func Calculate () {
        if self.T.IsValid && self.SHBG.IsValid && self.A.IsValid {
            self.cft0.Value = self.Calc.Vermulen()
            self.cft1.Value = self.Calc.Sodegard()
            self.cft2.Value = self.Calc.EmadiKonjin()
            
            fT0.stringValue = self.cft0.ToString(self.T)
            fT1.stringValue = self.cft1.ToString(self.T)
            fT2.stringValue = self.cft2.ToString(self.T)
          
            fT0.textColor = self.cft0.State()
            fT1.textColor = self.cft1.State()
            fT2.textColor = self.cft2.State()
            
            if self.E.IsValid && self.C.IsValid && self.DHT.IsValid && self.E1.IsValid && self.CBG.IsValid {
                self.cft3.Value = self.Calc.Mazer()
                fT3.stringValue = self.cft3.ToString(self.T)
                fT3.textColor = self.cft3.State()
            } else {
               fT3.stringValue = ""
            }
        } else {
            fT0.stringValue = ""
            fT1.stringValue = ""
            fT2.stringValue = ""
            fT3.stringValue = ""
        }
    }

}
