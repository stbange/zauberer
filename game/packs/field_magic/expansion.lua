-- SPDX-License-Identifier: MIT
-- Permanent slots above 300 belong to the great-tower campaign.
FieldMagicExpansion={}
local E=FieldMagicExpansion

E.retired={
    fine_emberseed=true,fine_frostsalt=true,blue_roof_carpet=true,moth_of_the_cinders=true,
    sprint_past_a_watchman=true,long_journeys_ration=true,quiet_hunger=true,faint_as_a_window=true,
    gentle_greeting=true,kind_word=true,borrow_a_minute_at_the_bench=true,loan_an_hour_to_the_clock=true,
}
E.revisions={
    prime_the_pump=true,copper_stairwalker=true,bridge_keepers_blessing=true,hell_archive_custodian=true,
    read_the_last_oath=true,fireball=true,flight=true,shatter_the_surface=true,freshen_drinking_water=true,
    invisibility=true,lightning_bolt=true,affection=true,animate_a_stone_fox=true,borrow_tomorrows_rain=true,
    frost_across_the_ford=true,
}

-- ID, school, eligible art, preparation seconds, duration, range metres,
-- maximum delivered quantity, physical station floor (zero means outdoors).
E.definitions={
    {"meniscus_memory","alchemy","alchemy",18,900,0,1,6},
    {"telltale_joint","alchemy","alchemy",18,600,0,1,6},
    {"counterpoise_at_rest","artifacts","artifact",30,30,0,40,10},
    {"porters_return_bell","artifacts","artifact",30,14400,40,1,10},
    {"keeper_of_the_chalk_edge","wards","circle",60,1200,10,1,9},
    {"guest_right_chime","wards","circle",60,14400,0,1,10},
    {"bailiff_of_borrowed_keys","demons","summon",24,3600,0,1,10},
    {"echo_of_the_lost_arch","divination","cast",0,0,3,3,1},
    {"which_silt_came_first","divination","enchant",30,0,0,2,8},
    {"meridian_witness","divination","artifact",30,86400,0,1,16},
    {"potters_second_firing","fire","enchant",30,180,0,1000,7},
    {"thread_the_bell_shaft","flight","artifact",30,60,12,500,10},
    {"plumb_of_two_landings","force","artifact",30,60,7,200,8},
    {"linen_that_remembers_warmth","survival","enchant",30,900,0,8000,5},
    {"guests_screen","veils","enchant",30,480,0,1,5},
    {"vowel_in_fired_clay","lightning","enchant",30,30,0,1,11},
    {"light_along_the_ruling","lightning","cast",0,45,0,1,13},
    {"two_handed_oath","social","enchant",30,60,0,2,0},
    {"spirit_of_the_old_watercourse","spirits","summon",24,1800,0,1,0},
    {"bells_of_two_calendars","strange","artifact",30,0,0,2,14},
    {"margin_kept_for_winter","strange","enchant",30,31556926,0,1,13},
    {"belfry_dew","weather","circle",60,3600,0,250,19},
    {"mercy_of_the_millrace","weather","circle",60,600,40,2000,0},
    {"lee_for_the_linen_court","weather","circle",60,300,4,1,15},
}

function E.enabled(s) return s and s.world.tower_version==GreatTower.version end
function E.revised_country(s) return s.world.landscape and s.world.landscape.version>=2 end

local function instruments(s)
    local h=s.tower
    h.experiments=h.experiments or {}
    return h.experiments
end

local function until_time(s,law) return s.life.seconds+law.duration_s end

local function at_parish(s)
    if not Overland.active(s) then return false end
    local site=Overland.site(s.world,"parish")
    local x,z=Overland.position(s)
    return (x-site.x)^2+(z-site.z)^2<65^2
end

function E.prime_station(s)
    return GreatTower.inside(s) and s.tower.floor==2 and not s.tower.flight and s.x^2+(s.z+4)^2<3.2^2
end

local function bell_check(s)
    if not GreatTower.at_station(s,"freight") and not GreatTower.at_station(s,"upper_cage") then
        return "field_need_station"
    end
    local experiments=s.tower.experiments
    local bell=experiments and experiments.return_bell
    if bell and bell.expires>=s.life.seconds then return "field_bell_busy" end
    local tray=s.tower.delivery
    if not tray or not tray.blocked or tray.shelf~="solar"
        or math.abs(TowerHouse.cage_height(s,"solar")-GreatTower.base(10))>.42 then
        return "field_bell_need_tray"
    end
end

function E.available(s,law)
    if not E.enabled(s) then return end
    if law.channel=="ford_ice" then
        if not Ford.near(s) then return "field_need_ford" end
        local ice=Ford.ice(s)
        if ice and ice.expires>s.life.seconds then return "field_ford_bound" end
    elseif law.id=="two_handed_oath" and E.revised_country(s) then
        local marks=s.tower.experiments
        if marks and marks.oath or not Civilization.oath_ready(s,law.onset_s) then
            return "field_need_assent"
        end
        return
    elseif law.id=="prime_the_pump" and E.revised_country(s) then
        if not E.prime_station(s) then return "field_need_station" end
    elseif law.id=="telltale_joint" and E.revised_country(s) and not s.tools.condenser then
        return "missing_tool"
    elseif law.id=="bailiff_of_borrowed_keys" then
        local m=s.tower.experiments
        if m and m.key then return "field_key_busy" end
        if not Bailiff.target(s) then return "field_key_need_door" end
    elseif Bailiff.loan(s) and (law.op=="call" or law.id=="spirit_of_the_old_watercourse") then
        return "field_key_busy"
    elseif law.id=="mercy_of_the_millrace" and Millrace.enabled(s.world) then
        return Millrace.check(s)
    elseif law.id=="porters_return_bell" and s.world.landscape.version>=3 then
        return bell_check(s)
    end
    if not law.station then return end
    if law.station==0 then
        if not at_parish(s) then return "field_need_station" end
    elseif not GreatTower.inside(s) or s.tower.flight or law.station~=s.tower.floor then
        return "field_need_station"
    end
end

local experiments={}

function experiments.meniscus_memory(s,law,m)
    local fraction=s.batch.receiver
    local volume=math.floor(1000*s.batch.collected[fraction]+.5)
    m.meniscus={receiver=fraction,ml=volume,expires=until_time(s,law)}
    return volume,"millilitres"
end

function experiments.telltale_joint(s,law,m)
    m.collar={baseline=s.batch.spill,blue=false,expires=until_time(s,law),
        instrument=E.revised_country(s) and "stillhouse" or nil}
    return 0,"joints"
end

function experiments.counterpoise_at_rest(s,law,m)
    local d=s.tower.delivery
    if not d or not d.blocked or d.kg>law.magnitude then return 0,"seconds" end
    m.brake={parcel=d.id,expires=until_time(s,law)}
    return law.duration_s,"seconds"
end

function experiments.porters_return_bell(s,law,m)
    local d=s.tower.delivery
    if not d then return 0,"records" end
    local tied
    if s.world.landscape.version>=3 then
        if bell_check(s) then return 0,"records" end
        tied=s.life.seconds
    end
    m.return_bell={parcel=d.id,expires=until_time(s,law),tied=tied}
    return d.id,"records"
end

function experiments.keeper_of_the_chalk_edge(s,law,m)
    local _,reached=Circle.check(s,s.world.laws[3],s.circle)
    local edge,offset=GreatTower.chalk_edge(s)
    if reached<6 or not edge then return 0,"uses" end
    m.chalk={edge=edge,offset=offset,remaining=1,expires=until_time(s,law)}
    return 1,"uses"
end

function experiments.guest_right_chime(s,law,m)
    m.guest_chime={floor=s.tower.floor,incidents=FieldMagic.state(s).incidents,expires=until_time(s,law)}
    return 1,"uses"
end

function experiments.bailiff_of_borrowed_keys(s,law,m)
    return Bailiff.borrow(s,law,m),"keys"
end

function experiments.echo_of_the_lost_arch(s)
    local dx,dz=s.x,s.z+4
    if dx*dx+dz*dz>9 then return 0,"metres" end
    return 1+s.tower.variants[1]%3,"metres"
end

function experiments.which_silt_came_first(s)
    local p=s.civil.proof
    if not (p.silt and p.beam) then return 0,"records" end
    return p.silt.year<p.beam.year and 1 or p.silt.year>p.beam.year and -1 or 0,"years"
end

function experiments.meridian_witness(s,law,m)
    m.meridian={expires=until_time(s,law),start=s.life.seconds,previous=Sky.read(s.world,s.life.seconds).hour}
    return 1,"days"
end

function experiments.potters_second_firing(s,law,m)
    if m.potter then return 0,"joules" end
    local q=math.min(law.magnitude,math.max(0,s.kettle.energy))
    Life.heat(s.kettle,-q)
    m.potter={joules=q,expires=until_time(s,law)}
    return q,"joules"
end

function experiments.thread_the_bell_shaft(s,law,m)
    local sample=s.lab.measure
    if sample.at~="hand" or m.guide then return 0,"grams" end
    local grams=sample.tare_g+sample.ml
    if grams>law.magnitude then return 0,"grams" end
    m.guide={grams=grams,expires=until_time(s,law)}
    sample.at="guide"
    return grams,"grams"
end

function experiments.plumb_of_two_landings(s,law,m)
    local offset=(s.tower.variants[8]-s.tower.variants[7])*37
    m.plumb={offset=offset,expires=until_time(s,law)}
    return offset,"millimetres"
end

function experiments.linen_that_remembers_warmth(s,law,m)
    if m.linen or (s.stock.linen or 0)<1 then return 0,"joules" end
    local joules=math.min(s.life.charge,law.magnitude)
    if joules<law.magnitude then return 0,"joules" end
    s.life.charge=s.life.charge-joules
    m.linen={joules=joules,expires=until_time(s,law)}
    FieldMagic.set(s,"warmth",24,law.duration_s)
    return joules,"joules"
end

function experiments.guests_screen(s,law,m)
    m.screen={floor=s.tower.floor,expires=until_time(s,law)}
    return law.duration_s,"seconds"
end

function experiments.vowel_in_fired_clay(s,law,m)
    m.syllable={word=law.word,expires=until_time(s,law)}
    return 1,"records"
end

function experiments.light_along_the_ruling(s,law,m)
    local record=s.civil.proof.copy
    if not record then return 0,"records" end
    m.raking={year=record.year,expires=until_time(s,law)}
    return 1,"records"
end

function experiments.two_handed_oath(s,law,m)
    if not E.revised_country(s) then
        if not s.civil.reproduced or not s.civil.proof.copy then return 0,"records" end
        m.oath={clause="ferry",speaker=s.world.witness,year=s.world.civilization.year,assent=s.life.seconds}
        return law.magnitude,"records"
    end
    return Civilization.oath_sign(s,m) and law.magnitude or 0,"records"
end

function experiments.spirit_of_the_old_watercourse(s,law,m)
    local x,z=Overland.position(s)
    local bank=Overland.river_x(s.world,z)
    m.ferrier={bend_x=bank,bend_z=z-42,expires=until_time(s,law)}
    FieldMagic.bind(s,law,"river",4)
    return math.floor(math.sqrt((x-bank)^2+42^2)),"metres"
end

function experiments.bells_of_two_calendars(s)
    local a,b=s.civil.proof.beam,s.civil.proof.seal
    return a and b and a.year==b.year and 1 or 0,"records"
end

function experiments.margin_kept_for_winter(s,law,m)
    local day=(355-(s.world.orbit.epoch+math.floor(s.life.seconds/86400)))%365
    if day==0 then day=365 end
    m.margin={event=s.world.civilization.event,expires=s.life.seconds+day*86400}
    return day,"days"
end

function experiments.belfry_dew(s,law,m)
    local hour=Sky.read(s.world,s.life.seconds).hour
    local wet=hour<8 or hour>18
    m.dew={kg=wet and .25 or 0,expires=until_time(s,law)}
    return wet and 250 or 0,"millilitres"
end

function experiments.mercy_of_the_millrace(s,law,m)
    if Millrace.enabled(s.world) then return Millrace.start(s,law,m),"kg" end
    local flow=m.flow or {upstream=6000,meadow=0}
    local kg=math.min(flow.upstream,law.magnitude)
    flow.upstream=flow.upstream-kg
    flow.meadow=flow.meadow+kg
    m.flow=flow
    return kg,"kg"
end

function experiments.lee_for_the_linen_court(s,law,m)
    m.lee={floor=s.tower.floor,wind=-2,edge=2,expires=until_time(s,law)}
    return law.duration_s,"seconds"
end

function E.apply(s,law)
    return experiments[law.id](s,law,instruments(s))
end

function E.delivered(s,parcel)
    local m=s.tower.experiments
    local bell=m and m.return_bell
    if bell and parcel and parcel.id==bell.parcel and s.life.seconds<=bell.expires then
        m.bell_rung=parcel.id
        m.return_bell=nil
        if bell.tied then
            m.bell_receipt={parcel=parcel.id,tied=bell.tied,delivered=s.life.seconds,grams=parcel.kg*1000}
            local note=Practice.note(s,"field_bell_arrived",parcel.id)
            note.tag,note.origin="observation","breakfast_shelf"
            note.passages={{"tower.bell_receipt",parcel.id,parcel.kg*1000,(s.life.seconds-bell.tied)/60}}
        end
    end
end

function E.revise(s,law,aim)
    local id=law.id
    if id=="prime_the_pump" then
        if E.revised_country(s) then return TowerHouse.prime_still(s),"kg" end
        if s.works.well<.10 then return 0,"kg" end
        s.works.well=s.works.well-.10
        s.tower.priming_water=(s.tower.priming_water or 0)+.10
        return .10,"kg"
    elseif id=="read_the_last_oath" or id=="hell_archive_custodian" then
        local oath=s.civil.charter
        if id=="hell_archive_custodian" then oath=s.civil.proof.seal end
        return oath and 1 or 0,"records"
    elseif id=="freshen_drinking_water" then
        if s.stock.water<.10 then return 0,"grams" end
        s.tower.treated_water=math.min(s.stock.water,(s.tower.treated_water or 0)+.10)
        return 100,"grams"
    elseif id=="bridge_keepers_blessing" then
        FieldMagic.set(s,"ward/strain",1,law.duration_s)
        local record=FieldMagic.active(s,"ward/strain")
        record.bridge=FieldMagic.place(s)
        return 1,"charges"
    elseif id=="frost_across_the_ford" then
        if law.channel~="ford_ice" then
            if not at_parish(s) then return 0,"millimetres" end
            instruments(s).ice={kg=30,thickness_mm=6,joules=10020000,expires=until_time(s,law)}
            return 6,"millimetres"
        end
        return Ford.freeze(s,law,instruments(s)),"millimetres"
    elseif id=="borrow_tomorrows_rain" then
        local m=instruments(s)
        local pending=m.rain_debt
        if pending then return 0,"kg" end
        local at=FieldMagic.rain_address(s)
        if at~="tower" and at~="parish" then return 0,"kg" end
        local source=at=="tower" and "parish" or "tower"
        local have,space=FieldMagic.reservoir(s,source),FieldMagic.reservoir(s,at)
        local mass=math.min(.18,have,3-space)
        if mass<=0 then return 0,"kg" end
        FieldMagic.set_reservoir(s,source,have-mass)
        FieldMagic.set_reservoir(s,at,space+mass)
        m.rain_debt={from=source,to=at,kg=mass,expires=s.life.seconds+86400}
        return mass,"kg"
    elseif id=="shatter_the_surface" and aim and aim.id=="ground" then
        local m=instruments(s)
        m.chip={place=FieldMagic.place(s),x=aim.x,z=aim.z,kind="stone"}
    end
end

function E.advance(s)
    local m=s.tower and s.tower.experiments
    if not m then return end
    local seconds=s.life.seconds
    if m.millrace then Millrace.advance(s,m.millrace) end
    if m.ford_ice and m.ford_ice.solid>0 then Ford.advance(s,m.ford_ice) end
    local meniscus=m.meniscus
    if meniscus and seconds<=meniscus.expires then
        meniscus.ml=math.max(meniscus.ml,math.floor(s.batch.collected[meniscus.receiver]*1000+.5))
    end
    if m.collar and not m.collar.instrument and seconds<=m.collar.expires and s.batch.spill>m.collar.baseline then
        m.collar.blue=true
    end
    if m.return_bell then
        if m.return_bell.expires<seconds then m.return_bell=nil
        elseif not m.return_bell.tied and s.tower.breakfast then E.delivered(s,s.tower.breakfast) end
    end
    local chime=m.guest_chime
    if chime and seconds<=chime.expires and GreatTower.inside(s) and s.tower.floor==chime.floor
        and FieldMagic.state(s).incidents>chime.incidents then
        m.chime_rung=true
        m.guest_chime=nil
    end
    local meridian=m.meridian
    if meridian and seconds<=meridian.expires then
        local hour=Sky.read(s.world,seconds).hour
        if not meridian.reading and meridian.previous<12 and hour>=12 and FieldMagic.weather(s,"cloud")<70 then
            meridian.reading=math.floor((seconds-(hour-12)*3600)/60+.5)
        end
        meridian.previous=hour
    end
    local loan=Bailiff.loan(s)
    if loan then Bailiff.advance(s,loan)
    elseif m.key and seconds>=m.key.expires then
        s.tower.doors[m.key.id]=true
        s.tower.door_revision=(s.tower.door_revision or 0)+1
        m.key=nil
    end
    if m.potter and seconds>=m.potter.expires then
        Life.heat(s.kettle,m.potter.joules)
        m.potter=nil
    end
    if m.guide and seconds>=m.guide.expires then
        s.lab.measure.at="bench"
        m.guide=nil
    end
    if m.margin and seconds>=m.margin.expires then
        local note=Practice.note(s,"history_read",m.margin.event)
        note.passages={{"history.receipt",s.world.civilization.year,"history.event."..m.margin.event,"history.source.copy"}}
        m.margin=nil
    end
    if m.dew and seconds>=m.dew.expires then
        s.tower.roof_water=(s.tower.roof_water or 0)+m.dew.kg
        m.dew=nil
    end
    if m.syllable and seconds>=m.syllable.expires then
        m.repeated=m.syllable.word
        m.syllable=nil
    end
    local debt=m.rain_debt
    if debt and seconds>=debt.expires then
        local available,source=FieldMagic.reservoir(s,debt.to),FieldMagic.reservoir(s,debt.from)
        local paid=math.max(0,math.min(available,debt.kg,3-source))
        FieldMagic.set_reservoir(s,debt.to,available-paid)
        FieldMagic.set_reservoir(s,debt.from,source+paid)
        m.rain_paid=(m.rain_paid or 0)+paid
        debt.kg=debt.kg-paid
        if debt.kg<=.000001 then m.rain_debt=nil end
    end
end
