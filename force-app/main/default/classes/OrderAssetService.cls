public with sharing class OrderAssetService {

    public static void createAssets(
        List<Order> newOrders, Map<Id, Order> oldOrders
    ) {
        Set<Id> orderIds = new Set<Id>();

        for (Order ord : newOrders) {
            if (ord.Status == 'Activated' &&
                oldOrders.get(ord.Id).Status != 'Activated') {
                orderIds.add(ord.Id);
            }
        }
        System.debug('Activated Order IDs: ' + orderIds);
        if (orderIds.isEmpty()) return;

        List<OrderItem> items = [
            SELECT OrderId, Product2Id, Quantity, UnitPrice,
                   Product2.ProductCode, Order.Name,
                   Order.OrderNumber, Order.AccountId,
                   Order.OpportunityId
            FROM OrderItem
            WHERE OrderId IN :orderIds
            AND Product2.Family = 'Software'
        ];
        System.debug('Software Order Products: ' + items.size());

        List<Asset> assets = new List<Asset>();

        for (OrderItem item : items) {

            String orderName = String.isBlank(item.Order.Name)
                ? item.Order.OrderNumber : item.Order.Name;

            for (Integer i = 1; i <= item.Quantity; i++) {

                assets.add(new Asset(
                    Name = 'Asset ' + orderName + ' ' +
                           item.Product2.ProductCode + ' - ' + i,
                    AccountId = item.Order.AccountId,
                    Opportunity__c = item.Order.OpportunityId,
                    Order__c = item.OrderId,
                    Product2Id = item.Product2Id,
                    Price = item.UnitPrice,
                    PurchaseDate = Date.today(),
                    Status = 'Purchased',
                    Quantity = 1
                ));
            }
        }
        System.debug('Assets to be created: ' + assets.size());
        if (!assets.isEmpty()) {
            insert assets;
            OrderEntitlementService.createEntitlements(assets);
        }
    }
}