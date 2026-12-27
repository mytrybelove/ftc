//
//  Calc.swift
//  MTC-tool
//
//  Created by Дмитрий Белов on 23/06/2018.
//  Copyright © 2018-2026 Dmitry Belov
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 3 of the License, or
//  (at your option) any later version.
//

import Foundation

class TCalc {
    
    let T:ChemObj
    let A:ChemObj
    let E:ChemObj
    let S:ChemObj
    let C:ChemObj
    let DHT:ChemObj
    let E1:ChemObj
    let CBG:ChemObj
    
    init (T:ChemObj,A:ChemObj,E:ChemObj,S:ChemObj,C:ChemObj,DHT:ChemObj,E1:ChemObj,CBG:ChemObj) {
        self.T=T
        self.A=A
        self.E=E
        self.S=S
        self.C=C
        self.DHT=DHT
        self.E1=E1
        self.CBG=CBG
    }
    
    func x2root (a:Float, b:Float, c:Float) -> Float {
        let D:Float = b * b - 4 * a * c
        var x:Float
        if D >= 0 {
            x = (D.squareRoot()-b)/(2*a)
        } else {x=0}
        return x
    }
    
    func Vermulen () ->Float {
        let kt:Float = 1  //Testosteron dissociation constant according to Vermuelen
        let ka:Float = 0.000036 //Albumin dissociation constant according to Vermuelen
        
        let N:Float = ka * self.A.Value + 1
        let fa:Float = kt * N
        let fb:Float = kt * (self.S.Value - self.T.Value) + N
        let ft:Float = x2root(a: fa, b:fb, c:-self.T.Value)
        return ft
        
    }
    
    func Sodegard () ->Float {
        let kt:Float = 0.597 //Testosteron dissociation constant according to Sodegard
        let ka:Float = 0.0000406 //Albumin dissociation constant according to Sodegard
        
        let fa:Float = ka * kt * (self.S.Value + self.A.Value - self.T.Value) //+ ka + kt
        let fb:Float = 1 + kt * self.S.Value + ka * self.A.Value - (ka + kt) * self.T.Value
        let ft:Float  = x2root(a:fa, b:fb, c:-self.T.Value)
        return ft
    }
    
    func EmadiKonjin () ->Float {
        let kt:Float = 1.4 //Testosteron dissociation constant according to Emadi-Konjin
        let ka:Float = 0.000013 //Albumin dissociation constant according to Emadi-Konjin
        let N:Float = ka * self.A.Value + 1
        let fa:Float = kt * N
        let fb:Float = kt * (self.S.Value - self.T.Value) + N
        let ft:Float  = x2root(a:fa, b:fb, c:-self.T.Value)
        return ft
    }
    
    /// Association constants from the .NET calculator / Mazer 5-ligand model.
    /// Order: SHBG, albumin, CBG.
    private func ligandK(_ name: String) -> (Float, Float, Float) {
        switch name {
        case "T":
            return (1, 3.6e-5, 0.0031314)
        case "DHT":
            return (2.686122, 6.36e-5, 0.0005708)
        case "E2":
            return (0.4950561, 4.55e-5, 5.7e-6)
        case "E1":
            return (0.09375, 3.6e-5, 5e-7)
        case "F":
            return (0.001, 2.7e-6, 0.0522667)
        default:
            return (1, 3.6e-5, 0.0031314)
        }
    }
    
    private func binderK(_ name: String) -> (Float, Float, Float, Float, Float) {
        switch name {
        case "G":
            return (1, 2.686122, 0.4950561, 0.09375, 0.001)
        case "A":
            return (3.6e-5, 6.36e-5, 4.55e-5, 3.6e-5, 2.7e-6)
        case "C":
            return (0.0031314, 0.0005708, 5.7e-6, 5e-7, 0.0522667)
        default:
            return (1, 2.686122, 0.4950561, 0.09375, 0.001)
        }
    }
    
    func MazerEq1 (Ligand:String, Total:Float, S:Float, CBG:Float, A:Float) -> Float {
        let (k1, k2, k3) = ligandK(Ligand)
        return Total / (1 + k1 * S + k2 * A + k3 * CBG)
    }
    
    func MazerEq2 (Target:String, Total:Float, T:Float, DHT:Float, E2:Float, E1:Float, F:Float) -> Float {
        let (k1, k2, k3, k4, k5) = binderK(Target)
        return Total / (1 + k1 * T + k2 * DHT + k3 * E2 + k4 * E1 + k5 * F)
    }
    
    func Mazer () -> Float {
        let names:[String] = ["T", "DHT", "E2", "E1", "F", "G", "C", "A"]
        // E2 and E1 are stored as pmol/L; the binding model uses nmol/L.
        let total: [Float] = [
            self.T.Value,
            self.DHT.Value,
            self.E.Value / 1000,
            self.E1.Value / 1000,
            self.C.Value,
            self.S.Value,
            self.CBG.Value,
            self.A.Value
        ]
        var free = total
        var docalc: [Bool] = Array(repeating: true, count: 8)
        var step:Int = 0
        
        while docalc[0] {
            for i in 0...4 {
                if docalc[i] {
                    let estm = free[i]
                    free[i] = MazerEq1(Ligand: names[i], Total: total[i], S: free[5], CBG: free[6], A: free[7])
                    let delta = abs(free[i] - estm)
                    if delta < 0.001 * max(estm, 0.001) {
                        docalc[i] = false
                    }
                }
            }
            for i in 5...7 {
                if docalc[i] {
                    let estm = free[i]
                    free[i] = MazerEq2(Target: names[i], Total: total[i], T: free[0], DHT: free[1], E2: free[2], E1: free[3], F: free[4])
                    let delta = abs(free[i] - estm)
                    if delta < 0.001 * max(estm, 0.001) {
                        docalc[i] = false
                    }
                }
            }
            step += 1
            if step > 30 { docalc[0] = false }
        }
      
        return free[0]
    }
}
