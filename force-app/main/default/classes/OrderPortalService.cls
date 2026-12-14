public with sharing class OrderPortalService {

    public static void providePortalAccess(
        List<Order> newOrders, Map<Id, Order> oldOrders
    ) {

        Set<Id> oppIds = new Set<Id>();

        for (Order ord : newOrders) {

            if (ord.Status == 'Shipped' &&
                oldOrders.get(ord.Id).Status != 'Shipped' &&
                ord.OpportunityId != null) {

                oppIds.add(ord.OpportunityId);
            }
        }

        if (oppIds.isEmpty()) return;

        Set<Id> contactIds = new Set<Id>();

        List<OpportunityContactRole> roles = [
            SELECT ContactId
            FROM OpportunityContactRole
            WHERE OpportunityId IN :oppIds
            AND Role = 'Primary Support'
        ];

        for (OpportunityContactRole role : roles) {
            contactIds.add(role.ContactId);
        }

        if (!contactIds.isEmpty()) {
            System.enqueueJob(
                new OrderPortalQueueable(contactIds)
            );
        }
    }
}