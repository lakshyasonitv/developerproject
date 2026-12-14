public with sharing class OrderEntitlementService {

    public static void createEntitlements(List<Asset> assets) {

        if (assets.isEmpty()) return;

        Set<Id> productIds = new Set<Id>();
        Set<Id> oppIds = new Set<Id>();

        for (Asset ast : assets) {
            productIds.add(ast.Product2Id);
            oppIds.add(ast.Opportunity__c);
        }

        Map<Id, Product2> products = new Map<Id, Product2>([
            SELECT Id, POC__c
            FROM Product2
            WHERE Id IN :productIds
        ]);

        BusinessHours bh = [
            SELECT Id FROM BusinessHours
            WHERE Name = 'HireDesk Support'
            AND IsActive = true
            LIMIT 1
        ];

        List<Entitlement> entitlements = new List<Entitlement>();

        for (Asset ast : assets) {

            Integer days = products.get(ast.Product2Id).POC__c
                ? 90 : 365;

            entitlements.add(new Entitlement(
                Name = 'Ent' + ast.Name.substring(5),
                AccountId = ast.AccountId,
                AssetId = ast.Id,
                StartDate = ast.PurchaseDate,
                EndDate = ast.PurchaseDate.addDays(days),
                BusinessHoursId = bh.Id
            ));
        }

        insert entitlements;

        // Get Primary Support contacts
        List<OpportunityContactRole> roles = [
            SELECT OpportunityId, ContactId
            FROM OpportunityContactRole
            WHERE OpportunityId IN :oppIds
            AND Role = 'Primary Support'
        ];

        List<EntitlementContact> entContacts =
            new List<EntitlementContact>();

        for (Integer i = 0; i < assets.size(); i++) {
            for (OpportunityContactRole role : roles) {

                if (assets[i].Opportunity__c == role.OpportunityId) {

                    entContacts.add(new EntitlementContact(
                        EntitlementId = entitlements[i].Id,
                        ContactId = role.ContactId
                    ));
                }
            }
        }

        insert entContacts;
    }
}