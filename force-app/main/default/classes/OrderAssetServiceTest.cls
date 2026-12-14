@isTest
public class OrderAssetServiceTest {

    @isTest
    static void testAssetCreation() {

        // Create Account
        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        // Create Product
        Product2 prod = new Product2(
            Name = 'HireDesk',
            ProductCode = 'HD-001',
            Family = 'Software',
            IsActive = true
        );
        insert prod;

        // Get Standard Price Book
        Id pricebookId = Test.getStandardPricebookId();

        // Create Price Book Entry
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = pricebookId,
            Product2Id = prod.Id,
            UnitPrice = 5000,
            IsActive = true
        );
        insert pbe;

        // Create Order
        Order ord = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft',
            Pricebook2Id = pricebookId
        );
        insert ord;

        // Create Order Product
        OrderItem item = new OrderItem(
            OrderId = ord.Id,
            PricebookEntryId = pbe.Id,
            Quantity = 8,
            UnitPrice = 5000
        );
        insert item;

        // Check before activation
        System.assertEquals(
            0,
            [SELECT COUNT() FROM Asset WHERE Order__c = :ord.Id],
            'Draft Order should not have Assets.'
        );

        // Activate Order
        Test.startTest();

        ord.Status = 'Activated';
        update ord;

        Test.stopTest();

        // Retrieve created Assets
        List<Asset> assets = [
            SELECT Id, Quantity, Status, Price
            FROM Asset
            WHERE Order__c = :ord.Id
        ];

        System.assertEquals(
            8, assets.size(),
            'Eight Assets should be created.'
        );

        for (Asset ast : assets) {

            System.assertEquals(
                1, ast.Quantity,
                'Asset quantity should be 1.'
            );

            System.assertEquals(
                'Purchased', ast.Status,
                'Asset status should be Purchased.'
            );

            System.assertEquals(
                5000, ast.Price,
                'Asset price should be 5000.'
            );
        }
    }
}