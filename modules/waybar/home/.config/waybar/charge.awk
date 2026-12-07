# Waybar battery tooltip. power_supply exports microvolts, microamps and microwatts.
FNR == 1 {
    if (FNR < NR && type == "Battery" && present != "0") exit
    type = present = status = capacity = voltage = current = power = ""
}
/^POWER_SUPPLY_TYPE=/        { type = $2 }
/^POWER_SUPPLY_PRESENT=/     { present = $2 }
/^POWER_SUPPLY_STATUS=/      { status = $2 }
/^POWER_SUPPLY_CAPACITY=/    { capacity = $2 }
/^POWER_SUPPLY_VOLTAGE_NOW=/ { voltage = $2 }
/^POWER_SUPPLY_CURRENT_NOW=/ { current = $2 }
/^POWER_SUPPLY_POWER_NOW=/   { power = $2 }

function reading(value, unit) {
    return value == "" ? "—" : sprintf("%.1f %s", value / 1000000, unit)
}

END {
    if (type != "Battery" || present == "0") {
        print "{\"text\":\"\"}"
        exit
    }
    if (status !~ /^(Charging|Discharging|Not charging|Full)$/) status = "Unknown"
    if (capacity !~ /^[0-9]+$/ || capacity > 100) capacity = ""
    tooltip = (capacity == "" ? "Battery" : capacity "%") " · " status
    if (status == "Charging") {
        if (voltage != "" && voltage > 0) {
            if (current == "" && power != "") current = power * 1000000 / voltage
            if (power == "" && current != "") power = voltage * current / 1000000
        }
        tooltip = tooltip "\\n" reading(voltage, "V") "\\n" reading(current, "A") "\\n" reading(power, "W")
    }
    # Same thresholds as waybar's battery states; a charging battery is never flagged.
    class = ""
    if (capacity != "" && status != "Charging" && status != "Full") {
        if (capacity <= 10) class = "critical"
        else if (capacity <= 20) class = "warning"
    }
    printf "{\"text\":\"Battery\",\"percentage\":%d,\"tooltip\":\"%s\",\"class\":\"%s\"}\n", capacity + 0, tooltip, class
}
