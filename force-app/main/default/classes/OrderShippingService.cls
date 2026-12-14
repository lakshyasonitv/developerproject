public with sharing class OrderShippingService {

    public static void updateAssets(
        List<Order> newOrders, Map<Id, Order> oldOrders
    ) {

        Map<Id, Date> shipDates = new Map<Id, Date>();

        for (Order ord : newOrders) {

            if (ord.Status == 'Shipped' &&
                oldOrders.get(ord.Id).Status != 'Shipped') {

                shipDates.put(
                    ord.Id,
                    ord.Ship_Date__c == null
                        ? Date.today() : ord.Ship_Date__c
                );
            }
        }

        if (shipDates.isEmpty()) return;

        List<Asset> assets = [
            SELECT Id, Order__c
            FROM Asset
            WHERE Order__c IN :shipDates.keySet()
        ];

        for (Asset ast : assets) {
            ast.Status = 'Shipped';
            ast.Actual_Ship_Date__c = shipDates.get(ast.Order__c);
        }

        update assets;
    }
}