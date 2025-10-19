local activeRopes = {}
local isAttachedToRope = false
local attachedRope = nil
local nearRope = false
local currentAnchor = nil
local dynamicAnchors = {}
local anchorIdCounter = 1

function ShowNotification(msg)
    SetNotificationTextEntry("STRING")
    AddTextComponentString(msg)
    DrawNotification(false, false)
end

function Draw3DText(x, y, z, text)
    local onScreen, _x, _y = World3dToScreen2d(x, y, z)
    
    if onScreen then
        SetTextScale(0.35, 0.35)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextColour(255, 255, 255, 215)
        SetTextEntry("STRING")
        SetTextCentre(1)
        AddTextComponentString(text)
        DrawText(_x, _y)
    end
end

function CalculateRopeEndPosition(startCoords, desiredLength)
    local endZ = startCoords.z - desiredLength
    
    local rayHandle = StartShapeTestRay(
        startCoords.x, startCoords.y, startCoords.z,
        startCoords.x, startCoords.y, endZ,
        1,
        0,
        7
    )
    
    local _, hit, hitCoords, _, _ = GetShapeTestResult(rayHandle)
    
    if hit == 1 then
        return hitCoords
    else
        return vector3(startCoords.x, startCoords.y, endZ)
    end
end

function DeployRope(anchor)
    if activeRopes[anchor.name] then
        if activeRopes[anchor.name].rope then
            DeleteRope(activeRopes[anchor.name].rope)
        end
        activeRopes[anchor.name] = nil
        ShowNotification(Config.Notifications.RopeRemoved)
        SendNUIMessage({type = "hideUI"})
        
        if attachedRope and attachedRope.anchor.name == anchor.name then
            isAttachedToRope = false
            attachedRope = nil
        end
        
        return
    end

    local anchorCoords = anchor.coords
    
    local shortLength = 0.50 
    
    local endCoords = vector3(anchorCoords.x, anchorCoords.y, anchorCoords.z - shortLength)
    
    local actualLength = #(vector3(anchorCoords.x, anchorCoords.y, anchorCoords.z) - endCoords)
    
    RopeLoadTextures()
    
    local ropeInitialPhysicalLength = actualLength * 1.05 
    
    local rope = AddRope(
        anchorCoords.x, anchorCoords.y, anchorCoords.z,
        0.0, 0.0, 0.0,
        ropeInitialPhysicalLength,
        Config.RopeType,
        Config.MaxRopeLength * 1.5,
        0.5,
        Config.RopeThickness,
        false,
        false,
        true,
        1.0,
        false
    )
    
    while not RopeAreTexturesLoaded() do Wait(0) end
    
    ActivatePhysics(rope)
    Wait(100)
    
    local vertexCount = GetRopeVertexCount(rope)
    PinRopeVertex(rope, vertexCount - 1, endCoords.x, endCoords.y, endCoords.z)
    
    RopeForceLength(rope, ropeInitialPhysicalLength)
    activeRopes[anchor.name] = { 
        rope = rope,
        anchor = anchor,
        length = actualLength,
        physicalLength = ropeInitialPhysicalLength,
        endCoords = endCoords,
        isPinned = true,
        lastUpdate = GetGameTimer()
    }
    
    ShowNotification(Config.Notifications.RopeDeployed)
    
    SendNUIMessage({
        type = "updateRope",
        length = math.floor(actualLength),
        maxLength = Config.MaxRopeLength
    })
end

function GetRopeEndCoords(rope)
    local vertexCount = GetRopeVertexCount(rope)
    if vertexCount > 0 then
        local x, y, z = GetRopeVertexCoord(rope, vertexCount - 1)
        return vector3(x, y, z)
    end
    return nil
end

function ExtendRope(anchorName, delta)
    local ropeData = activeRopes[anchorName]
    if ropeData then
        local newLength = ropeData.length + delta
        if newLength > Config.MaxRopeLength then
            newLength = Config.MaxRopeLength
            ShowNotification(Config.Notifications.MaxLengthReached)
        end
        if newLength < Config.MinRopeLength then
            newLength = Config.MinRopeLength
            ShowNotification(Config.Notifications.MinLengthReached)
        end
        
        local endCoords = CalculateRopeEndPosition(ropeData.anchor.coords, newLength)
        local actualLength = #(vector3(ropeData.anchor.coords.x, ropeData.anchor.coords.y, ropeData.anchor.coords.z) - endCoords)
        local physicalLength = actualLength * 1.05
        
        local vertexCount = GetRopeVertexCount(ropeData.rope)
        UnpinRopeVertex(ropeData.rope, vertexCount - 1)
        
        RopeForceLength(ropeData.rope, physicalLength)
        PinRopeVertex(ropeData.rope, vertexCount - 1, endCoords.x, endCoords.y, endCoords.z)

        ropeData.length = actualLength
        ropeData.physicalLength = physicalLength
        ropeData.endCoords = endCoords
        
        TriggerServerEvent('rescueRope:sync', {name = anchorName, action = 'update', length = actualLength})
        SendNUIMessage({
            type = "updateRope",
            length = math.floor(actualLength),
            maxLength = Config.MaxRopeLength
        })
    end
end

function AttachToRope(ropeData)
    local ped = PlayerPedId()
    if not isAttachedToRope then
        local boneIndex = GetEntityBoneIndexByName(ped, "SKEL_Spine3")
        RopeAttachCgoToVtx(ropeData.rope, ped, 0.0, 0.0, 0.0, true)
        isAttachedToRope = true
        attachedRope = ropeData
        FreezeEntityPosition(ped, false)
        ShowNotification(Config.Notifications.AttachedToRope)
        
        if Config.UseRaycast then
            SetRopeWinding(ropeData.rope, 0.0)
        end
    end
end

function DetachFromRope()
    if isAttachedToRope then
        local ped = PlayerPedId()
        DetachRopeFromEntity(attachedRope.rope, ped)
        isAttachedToRope = false
        attachedRope = nil
        ShowNotification(Config.Notifications.DetachedFromRope)
    end
end

RegisterNetEvent('rescueRope:syncClient')
AddEventHandler('rescueRope:syncClient', function(data, serverId)
    if serverId == GetPlayerServerId(PlayerId()) then return end
    
    if data.action == 'add' then
        local anchor = data.anchor
        
        local shortLength = data.length 
        local endCoords = vector3(anchor.coords.x, anchor.coords.y, anchor.coords.z - shortLength)
        local actualLength = #(vector3(anchor.coords.x, anchor.coords.y, anchor.coords.z) - endCoords)
        local physicalLength = actualLength * 1.05 
        
        RopeLoadTextures()
        
        local rope = AddRope(
            anchor.coords.x, anchor.coords.y, anchor.coords.z,
            0.0, 0.0, 0.0,
            physicalLength,
            Config.RopeType,
            Config.MaxRopeLength * 1.5,
            0.5,
            Config.RopeThickness,
            false,
            false,
            true,
            1.0,
            false
        )
        
        while not RopeAreTexturesLoaded() do Wait(0) end
        
        ActivatePhysics(rope)
        Wait(100)
        
        local vertexCount = GetRopeVertexCount(rope)
        PinRopeVertex(rope, vertexCount - 1, endCoords.x, endCoords.y, endCoords.z)
        RopeForceLength(rope, physicalLength)
        
        activeRopes[data.name] = { 
            rope = rope,
            anchor = anchor,
            length = actualLength,
            physicalLength = physicalLength,
            endCoords = endCoords,
            isPinned = true,
            lastUpdate = GetGameTimer()
        }
    elseif data.action == 'remove' then
        if activeRopes[data.name] then
            DeleteRope(activeRopes[data.name].rope)
            activeRopes[data.name] = nil
        end
    elseif data.action == 'update' then
        if activeRopes[data.name] then
            local ropeData = activeRopes[data.name]
            local newLength = data.length 
            
            local endCoords = CalculateRopeEndPosition(ropeData.anchor.coords, newLength)
            local actualLength = #(vector3(ropeData.anchor.coords.x, ropeData.anchor.coords.y, ropeData.anchor.coords.z) - endCoords)
            local physicalLength = actualLength * 1.05
            
            local vertexCount = GetRopeVertexCount(ropeData.rope)
            UnpinRopeVertex(ropeData.rope, vertexCount - 1)
            
            RopeForceLength(ropeData.rope, physicalLength)
            PinRopeVertex(ropeData.rope, vertexCount - 1, endCoords.x, endCoords.y, endCoords.z)
            
            ropeData.length = actualLength
            ropeData.physicalLength = physicalLength
            ropeData.endCoords = endCoords
        end
    end
end)

RegisterNetEvent('rescueRope:syncAnchorClient')
AddEventHandler('rescueRope:syncAnchorClient', function(anchor, action)
    if action == 'init' then
        dynamicAnchors = {}
        for _, anc in ipairs(anchor) do
            dynamicAnchors[anc.id] = anc
        end
        anchorIdCounter = #anchor + 1 
    elseif action == 'add' then
        dynamicAnchors[anchor.id] = anchor
        anchorIdCounter = math.max(anchorIdCounter, anchor.id + 1)
    elseif action == 'remove' then
        dynamicAnchors[anchor.id] = nil
    end
end)

RegisterNetEvent('rescueRope:permissionResult')
AddEventHandler('rescueRope:permissionResult', function(hasPermission, action)
    if action == 'spawn' then
        if hasPermission or not Config.DynamicAnchorPermission then
            local pedCoords = GetEntityCoords(PlayerPedId())
            local newId = anchorIdCounter
            local anchor = {
                id = newId,
                name = 'dynamic_' .. newId,
                coords = pedCoords,
                heading = GetEntityHeading(PlayerPedId()),
                enabled = true,
                permanent = false
            }
            TriggerServerEvent('rescueRope:syncAnchor', anchor, 'add')
            ShowNotification(Config.Notifications.AnchorSpawned)
        else
            ShowNotification(Config.Notifications.NoPermission)
        end
    elseif action == 'remove' then
        if hasPermission or not Config.DynamicAnchorPermission then
            if currentAnchor and not currentAnchor.permanent then
                TriggerServerEvent('rescueRope:syncAnchor', currentAnchor, 'remove')
                ShowNotification(Config.Notifications.AnchorRemoved)
            else
                ShowNotification(Config.Notifications.NoAnchorNearby)
            end
        else
            ShowNotification(Config.Notifications.NoPermission)
        end
    end
end)

CreateThread(function()
    TriggerServerEvent('rescueRope:requestAnchors')
    RopeLoadTextures()

    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local pedCoords = GetEntityCoords(ped)
        currentAnchor = nil
        nearRope = false
        local hasActiveRope = false

        local allAnchors = {}
        for _, anchor in pairs(Config.AnchorPoints) do table.insert(allAnchors, anchor) end
        for _, anchor in pairs(dynamicAnchors) do table.insert(allAnchors, anchor) end

        for _, anchor in ipairs(allAnchors) do
            local dist = #(pedCoords - anchor.coords)
            
            if dist < 5.0 then
                currentAnchor = anchor
            end

            if dist < 15.0 then
                Draw3DText(anchor.coords.x, anchor.coords.y, anchor.coords.z + 1.0, ('Anchor (E to use: %s)'):format(anchor.name))
            end
        end

        for ropeName, ropeData in pairs(activeRopes) do
            local ropeEndCoords = GetRopeEndCoords(ropeData.rope)
            hasActiveRope = true
            
            if ropeEndCoords then
                local dist = #(pedCoords - ropeEndCoords)
                
                if dist < 5.0 then
                    nearRope = true
                    Draw3DText(ropeEndCoords.x, ropeEndCoords.y, ropeEndCoords.z + 0.5, 'Rope End (E to attach)')
                end

                if dist > 30.0 then
                    ShowNotification(Config.Notifications.TooFarFromRope)
                    if attachedRope and attachedRope.anchor.name == ropeName then
                        DetachFromRope()
                    end
                end
            end
        end

        if hasActiveRope and Config.ShowUI and not isAttachedToRope then sleep = Config.RaycastUpdateInterval end
        
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        Wait(0)
        
        if isAttachedToRope then
            if IsControlJustPressed(0, Config.Keys.DetachFromRope) then
                DetachFromRope()
            end
        end

        local ropeDeployed = false
        local deployedAnchorName = nil
        for name, _ in pairs(activeRopes) do ropeDeployed = true; deployedAnchorName = name; break end

        if ropeDeployed then
            if IsControlPressed(0, Config.Keys.ExtendRope) then
                ExtendRope(deployedAnchorName, Config.RopeExtendSpeed)
            end
            if IsControlPressed(0, Config.Keys.RetractRope) then
                ExtendRope(deployedAnchorName, -Config.RopeExtendSpeed)
            end

            if Config.UseRaycast then
                for ropeName, ropeData in pairs(activeRopes) do
                    if GetGameTimer() > ropeData.lastUpdate + Config.RaycastUpdateInterval then
                        local anchorCoords = ropeData.anchor.coords
                        local currentLength = ropeData.length
                        
                        local rayHandle = StartShapeTestRay(anchorCoords.x, anchorCoords.y, anchorCoords.z, anchorCoords.x, anchorCoords.y, anchorCoords.z - Config.MaxRopeLength, 1, 0, 7)
                        local _, hit, hitCoords, _, _ = GetShapeTestResult(rayHandle)
                        
                        if hit == 1 and #(hitCoords - anchorCoords) > 1.0 then
                            local vertexCount = GetRopeVertexCount(ropeData.rope)
                            local bestX, bestY, bestZ = table.unpack(hitCoords)
                            
                            PinRopeVertex(ropeData.rope, vertexCount - 1, bestX, bestY, bestZ)
                            ropeData.endCoords = vector3(bestX, bestY, bestZ)
                            
                            local newActualLength = #(vector3(anchorCoords.x, anchorCoords.y, anchorCoords.z) - ropeData.endCoords)
                            local newPhysicalLength = newActualLength * 1.05
                            
                            RopeForceLength(ropeData.rope, newPhysicalLength)
                            ropeData.length = newActualLength
                            ropeData.physicalLength = newPhysicalLength
                            
                             SendNUIMessage({
                                type = "updateRope",
                                length = math.floor(newActualLength),
                                maxLength = Config.MaxRopeLength
                            })
                        end
                        ropeData.lastUpdate = GetGameTimer()
                    end
                end
            end

        end
    end
end)

RegisterCommand(Config.Commands.DeployRope, function()
    if not currentAnchor then
        if #activeRopes > 0 then
            for name, _ in pairs(activeRopes) do
                DeployRope({name = name})
                currentAnchor = nil
                break
            end
        else
            ShowNotification(Config.Notifications.NoAnchorNearby)
        end
    else
        DeployRope(currentAnchor)
    end
end, false)

RegisterCommand(Config.Commands.SpawnAnchor, function()
    if Config.AllowDynamicAnchors and #dynamicAnchors < Config.MaxDynamicAnchors then
        TriggerServerEvent('rescueRope:checkPermission', 'spawn')
    elseif not Config.AllowDynamicAnchors then
        ShowNotification(Config.Notifications.DynamicDisabled)
    else
        ShowNotification(Config.Notifications.MaxAnchorsReached)
    end
end, false)

RegisterCommand(Config.Commands.RemoveAnchor, function()
    if Config.AllowDynamicAnchors then
        TriggerServerEvent('rescueRope:checkPermission', 'remove')
    end
end, false)

CreateThread(function()
    while true do
        Wait(5)
        if IsControlJustPressed(0, Config.Keys.AttachToRope) then
            if nearRope then
                for _, ropeData in pairs(activeRopes) do
                    local ropeEndCoords = GetRopeEndCoords(ropeData.rope)
                    if ropeEndCoords and #(GetEntityCoords(PlayerPedId()) - ropeEndCoords) < 5.0 then
                        AttachToRope(ropeData)
                        break
                    end
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    
    for _, ropeData in pairs(activeRopes) do
        DeleteRope(ropeData.rope)
    end
    
    if isAttachedToRope then
        DetachFromRope()
    end
    
    RopeUnloadTextures()
end)