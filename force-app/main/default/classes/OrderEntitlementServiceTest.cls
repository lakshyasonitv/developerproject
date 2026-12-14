@isTest
public class OrderEntitlementServiceTest {

    @isTest
    static void testEntitlementCreation() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Product2 prod = new Product2(
            Name = 'HireDesk',
            POC__c = false,
            IsActive = true
        );
        insert prod;

        Opportunity opp = new Opportunity(
            Name = 'HireDesk Deal',
            AccountId = acc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today()
        );
        insert opp;

        Contact con = new Contact(
            LastName = 'Rahul',
            AccountId = acc.Id
        );
        insert con;

        insert new OpportunityContactRole(
            OpportunityId = opp.Id,
            ContactId = con.Id,
            Role = 'Primary Support'
        );

        Asset ast = new Asset(
            Name = 'Asset TV HD-001 - 1',
            AccountId = acc.Id,
            Product2Id = prod.Id,
            Opportunity__c = opp.Id,
            PurchaseDate = Date.today(),
            Status = 'Purchased',
            Quantity = 1
        );
        insert ast;

        Test.startTest();

        OrderEntitlementService.createEntitlements(
            new List<Asset>{ast}
        );

        Test.stopTest();

        Entitlement ent = [
            SELECT Id, Name, AssetId, StartDate, EndDate
            FROM Entitlement
            WHERE AssetId = :ast.Id
        ];

        System.assertEquals(
            ast.Id, ent.AssetId,
            'Entitlement should be linked to the Asset.'
        );

        System.assertEquals(
            Date.today().addDays(365), ent.EndDate,
            'Support duration should be 365 days.'
        );

        System.assertEquals(
            1,
            [SELECT COUNT() FROM EntitlementContact
             WHERE EntitlementId = :ent.Id
             AND ContactId = :con.Id],
            'Primary Support Contact should be linked.'
        );
    }

    @isTest
    static void testPOCEntitlement() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Product2 prod = new Product2(
            Name = 'HireDesk POC',
            POC__c = true,
            IsActive = true
        );
        insert prod;

        Asset ast = new Asset(
            Name = 'Asset TV HD-002 - 1',
            AccountId = acc.Id,
            Product2Id = prod.Id,
            PurchaseDate = Date.today(),
            Status = 'Purchased',
            Quantity = 1
        );
        insert ast;

        Test.startTest();

        OrderEntitlementService.createEntitlements(
            new List<Asset>{ast}
        );

        Test.stopTest();

        Entitlement ent = [
            SELECT EndDate
            FROM Entitlement
            WHERE AssetId = :ast.Id
        ];

        System.assertEquals(
            Date.today().addDays(90), ent.EndDate,
            'POC support duration should be 90 days.'
        );
    }
}