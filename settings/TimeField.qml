import QtQuick
import qs.components
import qs.i18n

// A time of day ("HH:mm"); an invalid one is kept in the field, with a
// message instead of the hint, and not saved.
Field {
    id: root

    property string value
    property bool invalid: false

    signal picked(string value)

    hint: invalid ? I18n.tr("settings.timeInvalid") : ""
    hintColor: invalid ? theme.color.urgent : theme.color.soft

    TextField {
        implicitWidth: 100
        text: root.value
        placeholder: root.value
        invalid: root.invalid
        onEdited: root.invalid = false
        onCommitted: text => {
            const time = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(text.trim());
            root.invalid = !time;
            if (time)
                root.picked(`${time[1].padStart(2, "0")}:${time[2]}`);
        }
    }
}
