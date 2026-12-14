@isTest
public class OrderBulkTest {

    @isTest
    static void testBulkOrders() {

        // Create Account
        Account acc = new Account(
            Name = 'Bulk Test Employer'
        );
        insert acc;

        // Create Contact
        Contact con = new Contact(
            FirstName = 'Rahul',
            LastName = 'Sharma',
            Email = 'bulk@example.com',
            AccountId = acc.Id,
            Drip_Campaign__c = false
        );
        insert con;

        // Create Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Bulk HireDesk Deal',
            AccountId = acc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today()
        );
        insert opp;

        // Assign Primary Support role
        insert new OpportunityContactRole(
            OpportunityId = opp.Id,
            ContactId = con.Id,
            Role = 'Primary Support'
        );

        // Create two Products
        Product2 normalProduct = new Product2(
            Name = 'HireDesk Normal',
            ProductCode = 'HD-001',
            Family = 'Software',
            POC__c = false,
            IsActive = true
        );

        Product2 pocProduct = new Product2(
            Name = 'HireDesk POC',
            ProductCode = 'HD-002',
            Family = 'Software',
            POC__c = true,
            IsActive = true
        );

        insert new List<Product2>{
            normalProduct, pocProduct
        };

        Id pricebookId = Test.getStandardPricebookId();

        // Create Price Book Entries
        PricebookEntry normalEntry = new PricebookEntry(
            Pricebook2Id = pricebookId,
            Product2Id = normalProduct.Id,
            UnitPrice = 5000,
            IsActive = true
        );

        PricebookEntry pocEntry = new PricebookEntry(
            Pricebook2Id = pricebookId,
            Product2Id = pocProduct.Id,
            UnitPrice = 3000,
            IsActive = true
        );

        insert new List<PricebookEntry>{
            normalEntry, pocEntry
        };

        // Create 50 Orders
        List<Order> orders = new List<Order>();

        for (Integer i = 1; i <= 50; i++) {

            orders.add(new Order(
                Name = 'Bulk Order ' + i,
                AccountId = acc.Id,
                OpportunityId = opp.Id,
                EffectiveDate = Date.today(),
                Pricebook2Id = pricebookId,
                Status = 'Draft'
            ));
        }

        insert orders;

        // Create Order Products
        List<OrderItem> items = new List<OrderItem>();

        for (Order ord : orders) {

            items.add(new OrderItem(
                OrderId = ord.Id,
                PricebookEntryId = normalEntry.Id,
                Quantity = 4,
                UnitPrice = 5000
            ));

            items.add(new OrderItem(
                OrderId = ord.Id,
                PricebookEntryId = pocEntry.Id,
                Quantity = 4,
                UnitPrice = 3000
            ));
        }

        insert items;

        Set<Id> orderIds = new Set<Id>();

        Test.startTest();

        // Activate all 50 Orders
        for (Order ord : orders) {
            ord.Status = 'Activated';
            orderIds.add(ord.Id);
        }

        update orders;

        // Verify Assets
        List<Asset> assets = [
            SELECT Id, Status, Quantity, Order__c
            FROM Asset
            WHERE Order__c IN :orderIds
        ];

        System.assertEquals(400, assets.size());

        for (Asset ast : assets) {
            System.assertEquals('Purchased', ast.Status);
            System.assertEquals(1, ast.Quantity);
        }

        // Verify Entitlements
        List<Entitlement> entitlements = [
            SELECT Id, AssetId, StartDate, EndDate,
                   Asset.Product2Id
            FROM Entitlement
            WHERE AssetId IN :assets
        ];

        System.assertEquals(400, entitlements.size());

        Integer normalCount = 0;
        Integer pocCount = 0;

        for (Entitlement ent : entitlements) {

            if (ent.Asset.Product2Id == pocProduct.Id) {

                System.assertEquals(
                    ent.StartDate.addDays(90),
                    ent.EndDate
                );

                pocCount++;

            } else {

                System.assertEquals(
                    ent.StartDate.addDays(365),
                    ent.EndDate
                );

                normalCount++;
            }
        }

        System.assertEquals(200, normalCount);
        System.assertEquals(200, pocCount);

        // Ship all 50 Orders
        for (Order ord : orders) {
            ord.Status = 'Shipped';
            ord.Ship_Date__c = Date.today();
        }

        update orders;

        Test.stopTest();

        // Verify shipped Assets
        List<Asset> shippedAssets = [
            SELECT Status, Actual_Ship_Date__c
            FROM Asset
            WHERE Order__c IN :orderIds
        ];

        System.assertEquals(400, shippedAssets.size());

        for (Asset ast : shippedAssets) {

            System.assertEquals('Shipped', ast.Status);

            System.assertEquals(
                Date.today(),
                ast.Actual_Ship_Date__c
            );
        }

        // Verify Entitlement Contacts
        Integer entitlementContactCount = [
            SELECT COUNT()
            FROM EntitlementContact
            WHERE EntitlementId IN :entitlements
            AND ContactId = :con.Id
        ];

        System.assertEquals(400, entitlementContactCount);

        // Verify Drip Campaign
        Contact updatedContact = [
            SELECT Drip_Campaign__c
            FROM Contact
            WHERE Id = :con.Id
        ];

        System.assertEquals(
            true,
            updatedContact.Drip_Campaign__c
        );

        // Verify Portal User
        List<User> users = [
            SELECT Id, IsActive, Profile.Name
            FROM User
            WHERE ContactId = :con.Id
        ];

        System.assertEquals(1, users.size());
        System.assertEquals(true, users[0].IsActive);

        System.assertEquals(
            'Customer Community Login User',
            users[0].Profile.Name
        );
    }
}