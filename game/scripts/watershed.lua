-- SPDX-License-Identifier: MIT
Watershed={}
local W=Watershed
local year=365.2422
local cycle=2*math.pi/year

function W.day(w,seconds)
    -- A shared boundary has one survey date on both banks.
    return w.orbit.epoch+math.floor(seconds/86400)
end

function W.measure(latitude,rate,day)
    local phase=day-(latitude<0 and year/2 or 0)
    local winter=math.cos((phase-25)*cycle)
    local rain=math.floor(rate*(.94+.42*winter)+.5)
    local evaporation=math.floor(rain*(.22-.12*winter)+.5)
    local cold=math.max(0,math.min(1,(math.abs(latitude)-30)/35))
    local function pack(when)
        return math.floor(rate*14*cold*(1+math.cos((when-52)*cycle))+.5)
    end
    local snow=pack(phase)
    local change=pack(phase+1)-snow
    local runoff=rain-evaporation-change
    return runoff,{rain=rain,evaporation=evaporation,snow=snow,snow_change=change,runoff=runoff}
end
