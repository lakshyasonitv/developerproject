trigger OrderTrigger on Order (after update) {

    OrderAssetService.createAssets(
        Trigger.new, Trigger.oldMap
    );

    OrderShippingService.updateAssets(
        Trigger.new, Trigger.oldMap
    );

    OrderPortalService.providePortalAccess(
        Trigger.new, Trigger.oldMap
    );
}