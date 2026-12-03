import QtQuick
import Caelestia.Config
import qs.services

StyledText {
    property real fill
    property int grade: Colours.light ? 0 : -25
    // Size rule (fork): a size is a token step, never a fraction of one.
    // icon.small - bar entries and list rows, icon.medium - buttons and panels,
    // icon.large - leading row icons, session buttons, toasts, icon.extraLarge - large standalone glyphs.
    // Integer multiples and sizes derived from geometry are allowed; fractional factors are not.
    property font fontStyle: Tokens.font.icon.small

    // fork contract: bind font sub-properties individually so instances that
    // override e.g. font.pointSize keep the Material Symbols family and axes
    readonly property font iconFont: Tokens.font.icon.size(fontStyle.pointSize).weight(fontStyle.weight).vaxes(fontStyle.variableAxes).fill(fill.toFixed(1)).grade(grade).build()

    font.family: iconFont.family
    font.pointSize: iconFont.pointSize
    font.weight: iconFont.weight
    font.variableAxes: iconFont.variableAxes
}
