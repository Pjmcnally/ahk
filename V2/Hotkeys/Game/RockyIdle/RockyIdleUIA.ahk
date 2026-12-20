/* Status: This currently doesn't work. It is in the middle of a refactor from image based search to UIA integration.

At this time mods have been released for the game which do what I am trying to do here but better. I am abandoning this
project for now. However, I want to keep this code as a way to remember how to use UIA as I may wish to use it for
other projects.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\"
#Include "Logger.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Extensions\"
#Include "Array.ahk"
; TODO: Incorporate new way to access UIA
; #Include "%A_LineFile%\..\..\..\..\Lib\External"
; #Include "UIA.ahk"
;@endregion Includes

;@region Hotkeys
;@format-disable ; Keep hotkey task lists on a single line.
#HotIf WinActive("ahk_exe Rocky Idle.exe")
F1::RunRockyIdle(["Boosts"])
F2::RunRockyIdle(["Boosts", "Slayer"])
F3::RunRockyIdle(["Boosts", "Farming"])
F4::RunRockyIdle(["Boosts", "Slayer", "Farming"])
F5::Reload() ; Stop all automation
#HotIf ; Clear HotIf
;@format-enable
;@endregion Hotkeys

;@region Functions
/**
 * Runs the Rocky Idle automation with the specified tasks.
 * @param {Array} taskList
 * The list of tasks to run.
 */
RunRockyIdle(taskList) {
    static rockyObj := RockyIdle()

    try {
        rockyObj.Run(taskList)
    } catch Error as e {
        throw e
    } finally {
        if (IsSet(rockyObj) && IsObject(rockyObj)) {
            rockyObj.Dispose()
        }
    }
}
;@endregion Functions

;@region Class RockyIdle
/**
 * @class RockyIdle
 * This class is responsible for running the Rocky Idle automation.
 */
class RockyIdle {
    /**
     * Initializes the placeholder UIA element, task tracking, and image directory.
     */
    __New() {
        ; this.UiaElement := UIA.ElementFromChromium("ahk_exe Rocky Idle.exe")
        this.UiaElement := ''
        this.TaskList := []
        this.SlayerTaskCount := 0
        this.SlayerTaskStartTick := 0
        this.SlayerTaskTimeout := 2 * 60 * 1000 ; 2 minutes (in milliseconds)
        SplitPath(A_LineFile, , &sourceDir)
        this.BaseImagePath := sourceDir . "\images"
    }

    /**
     * Runs the Rocky Idle automation with the specified tasks.
     * @param {Array} taskList
     * The list of tasks to run.
     */
    Run(TaskList) {
        this.TaskList := TaskList
        Logger.WriteInfo("Initializing Rocky Idle automation with tasks: [" . TaskList.Join(", ") . "]")

        TaskArray := Map(
            "Boosts", this.ActivateBoosts.Bind(),
            "Slayer", this.RunSlayer.Bind(),
            "Farming", this.RunFarm.Bind()
        )

        while (WinExist("ahk_exe Rocky Idle.exe")) {
            for (task in TaskList) {
                if (TaskArray.Has(task)) {
                    TaskArray[task]()
                } else {
                    Logger.WriteWarn("No function mapped for task: " . task)
                }
            }

            this.DisplayToolTip("Paused")
            Sleep(2000)
        }
    }

    /**
     * Displays a tooltip with the current status of the automation.
     * @param {String} Status
     * The current status of the automation.
     * @returns {Void}
     */
    DisplayToolTip(Status) {
        ToolTip("Automation Active with mode(s): [" . this.TaskList.Join(", ") . "]. Current Status: [" . Status . "]", 10, 10)
    }

    /**
     * Hides the tooltip.
     */
    HideToolTip() {
        ToolTip()
    }

    ;@region Farming
    /**
     * Runs the farming automation.
     */
    RunFarm() {
        this.DisplayToolTip("Running AutoFarm")
        Logger.WriteInfo("AutoFarm process started")

        while (this.CheckForAvailableHarvest()) {
            this.CycleFarm()
        }

        inactive := this.CheckInactiveFarm()
        for (farmType in inactive) {
            this.GoToFarmingPage(farmType)
            this.PlantFarm([
                farmType
            ])
        }

        Logger.WriteInfo("AutoFarm process complete")
    }

    /**
     * Checks if there are any available harvests.
     * @returns {Boolean}
     * Returns true if there are available harvests, false otherwise.
     */
    CheckForAvailableHarvest() {
        Logger.WriteInfo("Checking for available harvests.")
        return this.UiaElement.ElementExist({
            Name: "Done"
        })
    }

    /**
     * Cycles the farm by harvesting and replanting.
     */
    CycleFarm() {
        Logger.WriteInfo("Harvesting and replanting farm.")
        this.HarvestFromSideBar()
        this.PlantFarm([
            "Bush",
            "Tree"
        ])
    }

    /**
     * Harvests all available harvests from the side bar.
     */
    HarvestFromSideBar() {
        this.UiaElement.ElementFromPath({
            Name: "Done"
        }).Click()
        Sleep(1000)

        this.UiaElement.ElementFromPath({
            Name: "Claim All"
        }).Click()
        Sleep(1000)
    }

    /**
     * Plants the specified types of farm.
     * @param {Array} types
     * The types of farm to plant. Allowed values are "Bush" and "Tree".
     */
    PlantFarm(types) {
        if (types.Includes("Bush")) {
            this.PlantBushes()
        }

        if (types.Includes("Tree")) {
            this.PlantTrees()
        }
    }

    /**
     * Checks the sidebar for any inactive farming types.
     * @returns {Array}
     * Returns an array of inactive farming types. If no inactive types are found, an empty array is returned.
     */
    CheckInactiveFarm() {
        Logger.WriteInfo("Checking sidebar for missing farming types.")
        inactive := []

        if (!this.UiaElement.ElementExist({
            Name: "Bushes",
            T: 20
        })) {
            Logger.WriteWarn("No active bushes found. Adding to inactive list.")
            inactive.Push("Bush")
        }

        if (!this.UiaElement.ElementExist({
            Name: "Trees",
            T: 20
        })) {
            Logger.WriteWarn("No active trees found. Adding to inactive list.")
            inactive.Push("Tree")
        }

        return inactive
    }

    /**
     * Goes to the farming page.
     * @param {String} type
     * The type of farming to access. If not specified, the default farming page is accessed.
     */
    GoToFarmingPage(type := "") {
        Logger.WriteDebug("Activating farming page")
        this.UiaElement.FindElement({
            T: 26
        }, {
            T: 26
        }, {
            T: 5,
            i: 10
        }).Click()

        if (type) {
            Logger.WriteDebug("Access page for type: " . type)
        }

        if (type = "Bush") {
            this.UiaElement.FindElement({
                T: 0,
                i: 38
            }).Click()
        } else if (type = "Tree") {
            this.UiaElement.FindElement({
                T: 0,
                i: 39
            }).Click()
        }
    }

    /**
     * Plants bushes. The planted bushes are randomly selected from a list of active bushes.
     */
    PlantBushes() {
        activeBushes := [
            76, ; Gooseberry
            84, ; Blueberry
            92, ; Strawberry
            100, ; Blackberry
            108 ; Salmonberry
        ]

        randomBush := activeBushes.GetRandomItem()

        if (this.UiaElement.ElementExist({
            T: 20,
            I: randomBush
        })) {
            Logger.WriteDebug("Planting bush with ID: " . randomBush)
            this.UiaElement.FindElement({
                T: 20,
                I: randomBush
            }).Click()
        }
    }

    /**
     * Plants trees. The planted trees are randomly selected from a list of active trees.
     */
    PlantTrees() {
        activeTrees := [
            56, ; Pine
            66, ; Ebony
            76, ; Eucalyptus
            86, ; Baobab
            96 ; Canary
        ]

        randomTree := activeTrees.GetRandomItem()

        if (this.UiaElement.ElementExist({
            T: 20,
            I: randomTree
        })) {
            Logger.WriteDebug("Planting tree with ID: " . randomTree)
            this.UiaElement.FindElement({
                T: 20,
                I: randomTree
            }).Click()
        }
    }
    ;@endregion Farming

    ;@region Slayer
    /**
     * Runs the slayer automation.
     */
    RunSlayer() {
        this.DisplayToolTip("Running AutoSlayer - Tasks Completed: [" . this.SlayerTaskCount . "]")
        Logger.WriteInfo("Starting AutoSlayer process")
        if (this.CheckSlayerActive()) {
            this.CheckForStaleSlayerTask()
        } else {
            this.GetNewSlayerTask()
            this.StartSlayerTaskCombat()
        }

        Logger.WriteInfo("AutoSlayer process complete")
        Sleep(3000)
    }

    /**
     * Checks if there is an active slayer task.
     * @returns {Boolean}
     * Returns true if an active slayer task is found, false otherwise.
     */
    CheckSlayerActive() {
        Logger.WriteDebug("Checking if Slayer is active")
        slayerActive := this.UiaElement.ElementExist({
            Name: "Slayer Monster Category"
        })

        if (slayerActive) {
            Logger.WriteDebug("Slayer is active.")
        } else {
            Logger.WriteDebug("Slayer is not active.")
        }

        return slayerActive
    }

    /**
     * Checks if there is a stale slayer task. A task is considered stale if it has been running for longer than the timeout.
     */
    CheckForStaleSlayerTask() {
        currentTick := A_TickCount
        currentTaskDuration := A_TickCount - this.SlayerTaskStartTick

        Logger.WriteInfo("Checking For Stale Slayer Task")
        Logger.WriteDebug("Current tick: " . currentTick)
        Logger.WriteDebug("Slayer task start tick: " . this.SlayerTaskStartTick)
        Logger.WriteDebug("Current task duration: " . currentTaskDuration)
        Logger.WriteDebug("Slayer task timeout: " . this.SlayerTaskTimeout)

        if (currentTaskDuration > this.SlayerTaskTimeout) {
            Logger.WriteWarn("Current task running longer than timeout. Replacing Stale Minion")
            ; On way a task can fail is if no combat is active at all. This moves the button necessary to select the correct minion.
            ; By going to the monster page and starting combat it ensure that the button for the correct task is in the correct place.
            this.GoToMonsterPage()
            this.StartCombat()
            ; Select the correct task minion and start combat.
            this.StartSlayerTaskCombat()
        }
    }

    /**
     * Gets a new slayer task.
     */
    GetNewSlayerTask() {
        Logger.WriteInfo("Getting new slayer task.")
        this.GoToSlayerPage()

        this.UiaElement.ElementFromPath({
            T: 0,
            i: 43
        }).Click() ; Click "Get New Task" button.
        if (this.SlayerTaskCount > 0) {
            durationString := Format("{1:i}", (A_TickCount - this.SlayerTaskStartTick) / 1000)
            Logger.WriteInfo("Slayer task completed. Count: [" . this.SlayerTaskCount . "] Completed After: [" . durationString . "] seconds.")
        }
        this.SlayerTaskCount += 1

        Sleep(1000)
    }

    /**
     * Goes to the monster page.
     */
    GoToMonsterPage() {
        Logger.WriteDebug("Accessing monster page")
        this.UiaElement.ElementFromPath({
            T: 20,
            i: 19
        }).Click()
        Sleep(1000)
    }

    /**
     * Goes to the slayer page.
     */
    GoToSlayerPage() {
        Logger.WriteDebug("Accessing slayer page")
        this.UiaElement.ElementFromPath({
            T: 26
        }, {
            T: 26
        }, {
            T: 5,
            i: 13
        }).Click()
        Sleep(1000)
    }

    /**
     * Starts combat.
     * @returns {Boolean}
     * Returns true if combat is started, false otherwise.
     */
    StartCombat() {
        Logger.WriteDebug("Attempting to start combat.")
        this.UiaElement.FindElement({
            Name: "Fight"
        }).Click() ; Find first button with name "Fight" and click it.
        Sleep(1000)

        return true
    }

    /**
     * Starts the slayer task combat.
     */
    StartSlayerTaskCombat() {
        Logger.WriteInfo("Starting slayer task combat")
        this.AccessSlayerTaskMinionList()
        if (this.StartCombat()) {
            this.SlayerTaskStartTick := A_TickCount
            Logger.WriteDebug("Slayer task started at tick: " . A_TickCount)
        }
    }

    /**
     * Accesses the slayer task minion list.
     */
    AccessSlayerTaskMinionList() {
        Logger.WriteDebug("Clicking task type to get list of task minions")
        if (this.UiaElement.ElementExist({
            Name: "Slayer Monster Category"
        })) {
            this.UiaElement.ElementExist({
                Name: "Slayer Monster Category"
            }).Click()
            Sleep(1000)
        } else {
            Logger.WriteError("Slayer task type button not found. Unable to continue.")
            throw Error("Slayer task type button not found. Unable to continue.")
        }
    }
    ;@endregion Slayer

    ;@region Boosts
    /**
     * Activates the skill boost.
     */
    ActivateSkillBoost() {
        Logger.WriteInfo("Activating Skill Boost")
        this.UiaElement.ElementFromPath({
            T: 6,
            i: 10
        }).Click()
    }

    /**
     * Activates the combat boost.
     */
    ActivateCombatBoost() {
        Logger.WriteInfo("Activating Combat Boost")
        this.UiaElement.ElementFromPath({
            T: 6,
            i: 11
        }).Click()
    }

    /**
     * Activates both the skill and combat boosts.
     */
    ActivateBoosts() {
        this.DisplayToolTip("Activating Boosts")
        this.ActivateCombatBoost()
        this.ActivateSkillBoost()
        Sleep(3000)
    }
    ;@endregion Boosts

    /**
     * Disposes of the Rocky Idle automation.
     */
    Dispose() {
        this.HideToolTip()
    }
}
;@endregion Class RockyIdle
