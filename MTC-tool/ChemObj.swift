//
//  ChemObj.swift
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

class ChemObj: NSObject {
    
    var Value: Float!
    var Unit: [String]!
    var Converter:Float!
    var Lower: Float!
    var Upper: Float!
    var IsValid:Bool = false
    var IsMole: Bool = true
    var Txt:NSTextField!
    var MoleTxt:NSTextField!
    var GramTxt:NSTextField!
    var Stp:NSStepper!
    let NF = NumberFormatter()
    
    init(Unit:[String], Converter:Float, Value:Float, Lower:Float, Upper:Float) {
        self.Unit = Unit
        self.Converter=Converter
        self.Value=Value
        self.Lower=Lower
        self.Upper=Upper
    }

    func Bind(mole: NSTextField, gram: NSTextField) {
        self.MoleTxt = mole
        self.GramTxt = gram
        self.Txt = self.IsMole ? mole : gram
    }
    
    func Step (_ val: NSStepper) {
        if self.Txt == nil {
            val.isEnabled = false
                 self.IsValid=false
            return}
        self.MoleTxt?.isEnabled=false
        self.GramTxt?.isEnabled=false
        SetValue(Round(val.floatValue))
        self.IsValid=true
        ShowBoth()
        self.MoleTxt?.isEnabled=true
        self.GramTxt?.isEnabled=true
    }

    func Set (_ val:NSTextField) {
        let fromMole = self.GramTxt == nil || val !== self.GramTxt
        if fromMole {
            self.IsMole = true
            self.Txt = self.MoleTxt ?? val
            Apply(field: val, mole: true)
        } else {
            self.IsMole = false
            self.Txt = self.GramTxt ?? val
            Apply(field: val, mole: false)
        }
    }

    private func Apply(field: NSTextField, mole: Bool) {
        if (field.stringValue as NSString).length == 0 {
            self.IsValid=false
            if mole {
                self.GramTxt?.stringValue = ""
            } else {
                self.MoleTxt?.stringValue = ""
            }
        } else {
            if mole {
                self.Value = field.floatValue
            } else {
                self.Value = field.floatValue / self.Converter
            }
            self.IsValid=true
            if mole {
                self.GramTxt?.stringValue = Format(TwinValue())
            } else {
                self.MoleTxt?.stringValue = Format(self.Value)
            }
        }
        field.textColor=State()
        self.MoleTxt?.textColor=State()
        self.GramTxt?.textColor=State()
    }

    func ShowBoth() {
        if !self.IsValid {
            return
        }
        self.MoleTxt?.stringValue = Format(self.Value)
        self.GramTxt?.stringValue = Format(self.Value * self.Converter)
        self.MoleTxt?.textColor=State()
        self.GramTxt?.textColor=State()
    }
    
    func SetValue (_ val:Float) {
        if self.IsMole {self.Value=val} else {self.Value=val/self.Converter}
    }

    /// Number shown in the active unit. Stored `Value` remains molar.
    func DisplayValue() -> Float {
        if self.IsMole { return self.Value }
        return self.Value * self.Converter
    }

    /// Number in the alternate unit. Does not change stored `Value`.
    func TwinValue() -> Float {
        if self.IsMole { return self.Value * self.Converter }
        return self.Value
    }
    
    func Get () -> String {
        var result: String = ""
        if self.IsMole{
            result = String(self.Unit[0])
            if self.IsValid {
            result += "; "
          
            result += Format(TwinValue())
             result += ", "
            result += String(self.Unit[1])
            }
        }
        else {
            result = String(self.Unit[1])
                if self.IsValid {
            result += "; "
            result += Format(TwinValue())
             result += ", "
            result += String(self.Unit[0])
            }
            }
        
        return result
    }
    func Change () {
        self.IsMole = !self.IsMole
        if self.Txt != nil {
            self.Txt.stringValue = Format(DisplayValue())
        }
        self.Txt?.textColor=State()
    }
    
    func SetRange(lower: Float, upper: Float) {
        self.Lower = lower
        self.Upper = upper
        self.MoleTxt?.textColor = State()
        self.GramTxt?.textColor = State()
        self.Txt?.textColor = State()
    }

    func State () -> NSColor{
        if self.Value < self.Lower {return NSColor.blue}
        else if self.Value > self.Upper {return NSColor.purple}
        else {return NSColor.green}
    }
    
    
     func Round (_ val:Float) -> Float {
        let x: Float
        switch val {
        case 0..<0.001:
            x=100000
        case 0.001..<0.01:
            x=10000
        case 0.01..<0.09:
            x=1000
        case 0.09..<5:
            x=100
        case 5..<1000:
            x=10
        default:
            x=1
        }
        return (x * val as Float).rounded()/x
    }

    func Format (_ val:Float) -> String {
        let rounded = Round(val)
        if rounded == rounded.rounded() {
            return String(Int(rounded.rounded()))
        }
        return String(rounded)
    }
    
    func ToString (_ Denom: ChemObj) ->String {
        var result: String
        if self.IsMole{
            result = Format(DisplayValue())
            result += ", "
            result += String(self.Unit[0])
        }
        else {
            result = Format(DisplayValue())
            result += ", "
            result += String(self.Unit[1])
        }
        result += "; "
        result += String(Round(100*self.Value/Denom.Value))
        result += "%"
        
        return result
    }
    
}
