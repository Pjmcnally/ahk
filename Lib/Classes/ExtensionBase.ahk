;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Class ExtensionBase
/**
 * Base class for extending built-in AHK v2 classes and prototypes.
 * Subclasses must define `static Target := <ClassName>` (e.g., `static Target := Array`).
 */
class ExtensionBase {
    /**
     * Adds the extension methods for any class inheriting this at runtime.
     */
    static __New() {
        ; Do not run registration on ExtensionBase itself
        if (this = ExtensionBase)
            return

        if !this.HasOwnProp("Target")
            throw PropertyError("Extension class '" this.Prototype.__Class "' must define 'static Target'.", -1)

        targetClass := this.Target
        defineProp := Object.Prototype.DefineProp

        ; 1. Bind instance methods to Target.Prototype
        for propName in this.OwnProps() {
            if (propName = "__Init" || propName = "__New" || propName = "Prototype" || propName = "StaticMethods" || propName = "Target")
                continue

            if HasMethod(this, propName) {
                defineProp(targetClass.Prototype, propName, {
                    Call: this.%propName%
                })
            }
        }

        ; 2. Bind static methods to Target directly
        ; Static methods are defined under the StaticMethods class within the extension class
        if this.HasOwnProp("StaticMethods") {
            for propName in this.StaticMethods.OwnProps() {
                if (propName = "__Init" || propName = "__New" || propName = "Prototype")
                    continue

                methodObj := this.StaticMethods.%propName%
                if HasMethod(methodObj) {
                    boundMethod := methodObj.Bind(this.StaticMethods)
                    defineProp(targetClass, propName, {
                        Call: (self, args*) => boundMethod(args*)
                    })
                }
            }
        }
    }
}
;@endregion Class ExtensionBase
