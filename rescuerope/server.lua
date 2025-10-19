local dynamicAnchors = {}

RegisterServerEvent('rescueRope:sync')
AddEventHandler('rescueRope:sync', function(data)
    TriggerClientEvent('rescueRope:syncClient', -1, data, source)
end)

RegisterServerEvent('rescueRope:syncAnchor')
AddEventHandler('rescueRope:syncAnchor', function(anchor, action)
    local src = source

    if action == 'add' then
        table.insert(dynamicAnchors, anchor)
        TriggerClientEvent('rescueRope:syncAnchorClient', -1, anchor, 'add')
    elseif action == 'remove' then
        for i, existingAnchor in pairs(dynamicAnchors) do
            if existingAnchor.id == anchor.id then
                table.remove(dynamicAnchors, i)
                break
            end
        end
        TriggerClientEvent('rescueRope:syncAnchorClient', -1, anchor, 'remove')
    end
end)

RegisterServerEvent('rescueRope:checkPermission')
AddEventHandler('rescueRope:checkPermission', function(action)
    local src = source
    local hasPermission = false

    if IsPlayerAceAllowed(src, 'rescuerope.spawn') then
        hasPermission = true
    end

    TriggerClientEvent('rescueRope:permissionResult', src, hasPermission, action)
end)

RegisterServerEvent('rescueRope:requestAnchors')
AddEventHandler('rescueRope:requestAnchors', function()
    local src = source

    for _, anchor in pairs(dynamicAnchors) do
        TriggerClientEvent('rescueRope:syncAnchorClient', src, anchor, 'add')
    end
end)

AddEventHandler('playerJoining', function()
    local src = source
    Wait(5000)
    TriggerClientEvent('rescueRope:syncAnchorClient', src, dynamicAnchors, 'init')
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        print('^2[Rescue Rope] Server started.')
    end
end)