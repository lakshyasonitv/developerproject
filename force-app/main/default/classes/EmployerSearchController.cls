public with sharing class EmployerSearchController {

    @AuraEnabled
    public static Map<String, Object> searchEmployers(
        String name,
        String domain,
        String industry,
        String city,
        Integer pageNumber,
        String sortBy,
        String sortDirection
    ) {

        Integer pageSize = 10;

        String query = 'SELECT Id, Name, Domain__c, Industry, ' +
                       'BillingCity, Open_Positions__c FROM Account';

        List<String> conditions = new List<String>();
        Map<String, Object> binds = new Map<String, Object>();

        // Name filter
        if (String.isNotBlank(name)) {
            conditions.add('Name LIKE :nameFilter');
            binds.put('nameFilter', '%' + name + '%');
        }

        // Domain filter
        if (String.isNotBlank(domain)) {
            conditions.add('Domain__c = :domainFilter');
            binds.put('domainFilter', domain);
        }

        // Industry filter
        if (String.isNotBlank(industry)) {
            conditions.add('Industry = :industryFilter');
            binds.put('industryFilter', industry);
        }

        // Billing City filter
        if (String.isNotBlank(city)) {
            conditions.add('BillingCity LIKE :cityFilter');
            binds.put('cityFilter', '%' + city + '%');
        }

        // Add filters to the query
        if (!conditions.isEmpty()) {
            query += ' WHERE ' + String.join(conditions, ' AND ');
        }

        // Allowed sorting fields
        Set<String> allowedFields = new Set<String>{
            'Name',
            'Domain__c',
            'Industry',
            'BillingCity',
            'Open_Positions__c'
        };

        if (!allowedFields.contains(sortBy)) {
            sortBy = 'Name';
        }

        sortDirection = sortDirection == 'DESC' ? 'DESC' : 'ASC';

        query += ' ORDER BY ' + sortBy + ' ' + sortDirection + ', Id ASC';

        // Create pagination cursor
        Database.PaginationCursor cursor =
            Database.getPaginationCursorWithBinds(
                query,
                binds,
                AccessLevel.USER_MODE
            );

        Integer totalRecords = cursor.getNumRecords();

        Integer totalPages =
            (totalRecords + pageSize - 1) / pageSize;

        List<SObject> records = new List<SObject>();

        if (pageNumber == null || pageNumber < 1) {
            pageNumber = 1;
        }

        if (totalRecords > 0) {

            if (pageNumber > totalPages) {
                pageNumber = totalPages;
            }

            Integer position = (pageNumber - 1) * pageSize;

            Integer remainingRecords = totalRecords - position;
            Integer fetchSize = Math.min(pageSize, remainingRecords);

            records = cursor.fetchPage(position, fetchSize)
                .getRecords();
            
        } else {
            pageNumber = 0;
        }

        return new Map<String, Object>{
            'records' => records,
            'totalRecords' => totalRecords,
            'totalPages' => totalPages,
            'pageNumber' => pageNumber
        };
    }
}