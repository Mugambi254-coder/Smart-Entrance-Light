-- QuickApp: Smart Entrance Light with Safety Logic

-- Device IDs
local MOTION_SENSOR = 45
local LIGHT = 12
local OVERRIDE_SWITCH = 33

-- Variables
lastMotionTime = os.time()
overrideState = false
sunsetTime = ""

-- Convert "HH:MM" to minutes
function timeToMinutes(timeStr)
    local h, m = timeStr:match("(%d+):(%d+)")
    return tonumber(h) * 60 + tonumber(m)
end

-- Get current time in minutes
function getCurrentTimeMinutes()
    local t = os.date("*t")
    return t.hour * 60 + t.min
end

-- Check Motion Function
function checkMotion()
    local motion = fibaro.getValue(MOTION_SENSOR, "value")

    if motion == "1" then
        lastMotionTime = os.time()
        print("DEBUG: Motion detected at " .. os.date("%X"))
        return true
    else
        print("DEBUG: No motion detected")
        return false
    end
end

-- Fade-in Light ON
function fadeLightOn()
    print("DEBUG: Fading light ON")

    local function step(level)
        if level > 100 then
            print("DEBUG: Light reached 100% brightness")
            return
        end

        fibaro.call(LIGHT, "setValue", level)
        fibaro.setTimeout(300, function() step(level + 20) end)
    end

    step(0)
end

-- Turn Light OFF
function turnLightOff()
    fibaro.call(LIGHT, "turnOff")
    print("DEBUG: Light turned OFF")
end

-- Main Loop
function mainLoop()
    -- Get sunset time
    sunsetTime = fibaro.getValue(1, "sunsetHour")

    -- Get override state
    overrideState = fibaro.getValue(OVERRIDE_SWITCH, "value") == "1"

    print("DEBUG: Sunset time = " .. sunsetTime)
    print("DEBUG: Override state = " .. tostring(overrideState))

    -- Check override first
    if overrideState then
        print("DEBUG: Override is ON → Automation paused")
        turnLightOff()
        fibaro.setTimeout(5000, mainLoop)
        return
    end

    -- Time check
    local currentTime = getCurrentTimeMinutes()
    local sunsetMinutes = timeToMinutes(sunsetTime)

    print("DEBUG: Current time (min) = " .. currentTime)
    print("DEBUG: Sunset time (min) = " .. sunsetMinutes)

    local isAfterSunset = currentTime >= sunsetMinutes

    -- Motion check
    local motionDetected = checkMotion()

    if motionDetected and isAfterSunset then
        print("DEBUG: Conditions met → Turning ON light")
        fadeLightOn()
    elseif motionDetected and not isAfterSunset then
        print("DEBUG: Motion detected but before sunset → Light stays OFF")
    end

    -- Auto OFF logic (2 minutes = 120 seconds)
    if os.time() - lastMotionTime >= 120 then
        print("DEBUG: No motion for 2 minutes → Turning OFF light")
        turnLightOff()
    end

    -- Loop every 5 seconds
    fibaro.setTimeout(5000, mainLoop)
end

-- Start script
print("DEBUG: Smart Entrance Light Started")
mainLoop()