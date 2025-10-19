Config = {}

Config.MaxRopeLength = 100.0
Config.MinRopeLength = 5.0
Config.RopeExtendSpeed = 2.0
Config.RopeThickness = 0.15
Config.RopeType = 1

Config.UseRaycast = true
Config.RaycastDistance = 2.0
Config.RaycastUpdateInterval = 100
Config.RopeSegments = 10

Config.Keys = {
    ExtendRope = 11,
    RetractRope = 10,
    AttachToRope = 38,
    DetachFromRope = 73
}

Config.Commands = {
    DeployRope = "ropedeploy",
    DeployRopeDescription = "Deploy or remove a rescue rope at the nearest anchor point",
    SpawnAnchor = "spawnanchor",
    SpawnAnchorDescription = "Spawn a new anchor point at your current location",
    RemoveAnchor = "removeanchor",
    RemoveAnchorDescription = "Remove the nearest dynamic anchor point"
}

Config.AnchorPoints = {
    {name = 'anchor_1', coords = vector3(284.21, -305.57, 131.75), heading = 0.0, enabled = true, permanent = true},
    {name = 'anchor_2', coords = vector3(284.21, -305.57, 131.75), heading = 0.0, enabled = true, permanent = true},
    {name = 'anchor_3', coords = vector3(-1358.42, 4878.35, 142.18), heading = 90.0, enabled = true, permanent = true},
}

Config.AllowDynamicAnchors = true
Config.DynamicAnchorPermission = false
Config.MaxDynamicAnchors = 50
Config.SaveDynamicAnchors = false

Config.UIPosition = "right"
Config.ShowUI = true

Config.Notifications = {
    RopeDeployed = "Rescue rope deployed - Use PgUp/PgDn to adjust length",
    RopeRemoved = "Rescue rope removed",
    AttachedToRope = "Attached to rescue rope",
    DetachedFromRope = "Detached from rescue rope",
    TooFarFromRope = "Too far from rope end",
    MaxLengthReached = "Maximum rope length reached",
    MinLengthReached = "Minimum rope length reached",
    NoRopeDeployed = "No rope deployed at this location",
    AnchorSpawned = "Anchor point spawned",
    AnchorRemoved = "Anchor point removed",
    NoAnchorNearby = "No anchor point nearby",
    MaxAnchorsReached = "Maximum number of dynamic anchors reached",
    DynamicDisabled = "Dynamic anchors are disabled.",
    NoPermission = "You do not have permission for this action."
}