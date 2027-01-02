/*
Purpose:
    Game facts and automation strategy for Idle Wizard. Included by IdleWizard.ahk,
    which defines the AutomationStep, Scale and IdleWizard classes used here.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Time.ahk"
;@endregion Includes

;@region Class IdleWizardData
class IdleWizardData {
    ;@region GameFacts
    /**
     * Classes by name, listed in the order of the in-game selection screen.
     * Id is the save file `Hero` value. Position is where to click on the selection screen;
     * a class needs one before it can be selected by a plan.
     */
    static Classes := Map(
        ; Tier 1
        "Apprentice", {
            Id: 0,
            Tier: 1,
            RequiredLevel: 0,
            RequiredClasses: [],
            RequiredParagon: 0
        },
        "Druid", {
            Id: 2,
            Tier: 1,
            RequiredLevel: 1,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Demonologist", {
            Id: 1,
            Tier: 1,
            RequiredLevel: 1,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Necromancer", {
            Id: 5,
            Tier: 1,
            RequiredLevel: 1,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Arcanist", {
            Id: 4,
            Tier: 1,
            RequiredLevel: 5,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Prodigy", {
            Id: 3,
            Tier: 1,
            RequiredLevel: 11,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Voidmancer", {
            Id: 7,
            Tier: 1,
            RequiredLevel: 21,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Exorcist", {
            Id: 6,
            Tier: 1,
            RequiredLevel: 31,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Chronomancer", {
            Id: 8,
            Tier: 1,
            RequiredLevel: 36,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Umbramancer", {
            Id: 9,
            Tier: 1,
            RequiredLevel: 46,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Alchemist", {
            Id: 10,
            Tier: 1,
            RequiredLevel: 56,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Ironsoul", {
            Id: 11,
            Tier: 1,
            RequiredLevel: 61,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        "Abolisher", {
            Id: 12,
            Tier: 1,
            RequiredLevel: 66,
            RequiredClasses: [
                "Apprentice"
            ],
            RequiredParagon: 0
        },
        ; Tier 2
        "Shaman", {
            Id: 13,
            Tier: 2,
            RequiredLevel: 81,
            RequiredClasses: [
                "Apprentice",
                "Druid",
                "Necromancer"
            ],
            RequiredParagon: 22
        },
        "Heretic", {
            Id: 14,
            Tier: 2,
            RequiredLevel: 86,
            RequiredClasses: [
                "Apprentice",
                "Voidmancer",
                "Exorcist"
            ],
            RequiredParagon: 22
        },
        "Oni", {
            Id: 15,
            Tier: 2,
            RequiredLevel: 91,
            RequiredClasses: [
                "Apprentice",
                "Demonologist",
                "Ironsoul"
            ],
            RequiredParagon: 22
        },
        "Archon", {
            Id: 16,
            Tier: 2,
            RequiredLevel: 96,
            RequiredClasses: [
                "Apprentice",
                "Arcanist",
                "Abolisher"
            ],
            RequiredParagon: 22,
            Position: {
                X: 1400,
                Y: 215
            }
        },
        "Temporalist", {
            Id: 17,
            Tier: 2,
            RequiredLevel: 101,
            RequiredClasses: [
                "Apprentice",
                "Prodigy",
                "Chronomancer"
            ],
            RequiredParagon: 22
        },
        "Desolator", {
            Id: 18,
            Tier: 2,
            RequiredLevel: 106,
            RequiredClasses: [
                "Apprentice",
                "Umbramancer",
                "Alchemist"
            ],
            RequiredParagon: 22
        },
        ; Tier 3
        "The Tempest", {
            Id: 19,
            Tier: 3,
            RequiredLevel: 0,
            RequiredClasses: [
                "Archon",
                "Oni",
                "Desolator"
            ],
            RequiredParagon: 46
        },
        "The Demiurge", {
            Id: 20,
            Tier: 3,
            RequiredLevel: 0,
            RequiredClasses: [
                "Shaman",
                "Temporalist",
                "Heretic"
            ],
            RequiredParagon: 46
        },
        "The Dread", {
            Id: 21,
            Tier: 3,
            RequiredLevel: 0,
            RequiredClasses: [
                "Temporalist",
                "Desolator",
                "Heretic"
            ],
            RequiredParagon: 46
        },
        "The Defiance", {
            Id: 22,
            Tier: 3,
            RequiredLevel: 0,
            RequiredClasses: [
                "Archon",
                "Oni",
                "Shaman"
            ],
            RequiredParagon: 46
        }
    )
    ;@endregion GameFacts

    ;@region Strategy
    /**
     * Automation builds organized by class.
     * Phases map names to an AutomationStep or an Array of AutomationSteps.
     * Plans map names to ordered arrays of phase names.
     */
    static Builds := {
        Archon: {
            Phases: {
                Exile: AutomationStep((dur) => IdleWizard.Exile(dur), TimeSpan.FromMilliseconds(250), Scale.None, , "Exile"),
                SelectCharacter: AutomationStep((dur) => IdleWizard.SelectCharacter("Archon", dur), TimeSpan.FromSeconds(10), Scale.None, , "Select Character"),
                SelectPsychicCacophony: AutomationStep((dur) => IdleWizard.SelectPet(1850, 400, dur), TimeSpan.FromSeconds(1), Scale.None, , "Select Pet"),
                GatherVoidMana: AutomationStep((dur) => IdleWizard.GatherVoidMana(dur), TimeSpan.FromSeconds(2), Scale.Log, TimeSpan.FromSeconds(30), "Gather Void Mana"),
                ActivateWeapon: AutomationStep((dur) => IdleWizard.ActivateWeapon(dur), TimeSpan.FromMilliseconds(100), Scale.None, , "Activate Weapon"),
                ;@format array_style: collapse
                QuickRotation: IdleWizard.BuildQuickRotation([1, 2, 3, 4, 5, 6, 7, 8], TimeSpan.FromSeconds(5), Scale.None, "Phase = [Quick cycle]"),
                ;@format array_style: expand
                BuildUp: [
                    AutomationStep((dur) => IdleWizard.UseSet("1", dur, "Phase = [Startup]"), TimeSpan.FromMinutes(1), Scale.Log),
                    AutomationStep((dur) => IdleWizard.UseSet("2", dur, "Phase = [Counterspell]"), TimeSpan.FromMinutes(1), Scale.Log),
                    AutomationStep((dur) => IdleWizard.UseSet("3", dur, "Phase = [BuildUp w/SoulStealer]"), TimeSpan.FromMinutes(2), Scale.Mult),
                    AutomationStep((dur) => IdleWizard.UseSet("4", dur, "Phase = [BuildUp w/Debilitate]"), TimeSpan.FromMinutes(8), Scale.Mult)
                ],
                PreBurst: [
                    AutomationStep((dur) => IdleWizard.UseSet("6", dur, "Phase = [PreBurst - Charge Weapon]"), TimeSpan.FromSeconds(10), Scale.None),
                    AutomationStep((dur) => IdleWizard.UseSet("7", dur, "Phase = [PreBurst - Void Mana]"), TimeSpan.FromSeconds(10), Scale.None),
                    AutomationStep((dur) => IdleWizard.UseSet("8", dur, "Phase = [PreBurst - Burst]"), TimeSpan.FromSeconds(10), Scale.None)
                ],
                PetXp: [
                    AutomationStep((dur) => IdleWizard.UseSet("5", dur, "Phase = [PetXp]"), TimeSpan.FromMinutes(4), Scale.Log)
                ],
                Burst: [
                    AutomationStep((dur) => IdleWizard.UseSet("6", dur, "Phase = [Burst - Charge Weapon]"), TimeSpan.FromSeconds(10), Scale.None),
                    AutomationStep((dur) => IdleWizard.UseSet("7", dur, "Phase = [Burst - Void Mana]"), TimeSpan.FromSeconds(30), Scale.None),
                    AutomationStep((dur) => IdleWizard.UseSet("8", dur, "Phase = [Burst - Burst]"), TimeSpan.FromSeconds(30), Scale.None)
                ],
                FixMana: [
                    AutomationStep((dur) => IdleWizard.UseSet("3", dur, "Phase = [Quick mana fix]"), TimeSpan.FromSeconds(10), Scale.None)
                ]
            },
            Plans: {
                FullWithSs: [
                    "Exile",
                    "SelectCharacter",
                    "QuickRotation",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullWithPc: [
                    "Exile",
                    "SelectCharacter",
                    "QuickRotation",
                    "SelectPsychicCacophony",
                    "FixMana",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullFracturedSs: [
                    "Exile",
                    "QuickRotation",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullFracturedPc: [
                    "Exile",
                    "QuickRotation",
                    "SelectPsychicCacophony",
                    "FixMana",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullNoExile: [
                    "QuickRotation",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                BurstWithPetXp: [
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                Burst: [
                    "Burst"
                ]
            }
        }
    }
    ;@endregion Strategy
}
;@endregion Class IdleWizardData
