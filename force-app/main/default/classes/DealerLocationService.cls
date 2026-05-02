/**
 * @description Service class for dealer location lookup operations.
 *              Finds dealers based on customer zipcode using Zipcode_Dealer_Mapping__c.
 * @author Salesforce
 * @date 2026
 */
public with sharing class DealerLocationService {
    
    /**
     * @description Custom exception for dealer location operations
     */
    public class DealerLocationException extends Exception {}
    
    /**
     * @description Wrapper class for dealer information
     */
    public class DealerResult {
        public Id dealerId { get; set; }
        public String dealerName { get; set; }
        public String address { get; set; }
        public String city { get; set; }
        public String state { get; set; }
        public String zipcode { get; set; }
        public String phone { get; set; }
    }
    
    /**
     * @description Finds a dealer based on zipcode value
     * @param zipcodeValue The zipcode to search for (e.g., '411014')
     * @return DealerResult containing dealer details
     * @throws DealerLocationException if zipcode is invalid or no dealer found
     * @example
     * DealerResult dealer = DealerLocationService.findDealerByZipcode('411014');
     * System.debug('Dealer: ' + dealer.dealerName + ' at ' + dealer.city);
     */
    public static DealerResult findDealerByZipcode(String zipcodeValue) {
        if (String.isBlank(zipcodeValue)) {
            throw new DealerLocationException('Zipcode cannot be blank');
        }
        
        // Normalize zipcode
        String normalizedZipcode = zipcodeValue.trim();
        
        // First, find the Zipcode__c record
        List<Zipcode__c> zipcodes = [
            SELECT Id, Name, City__c, State__c, Country__c
            FROM Zipcode__c
            WHERE Name = :normalizedZipcode
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (zipcodes.isEmpty()) {
            throw new DealerLocationException('Zipcode not found: ' + normalizedZipcode);
        }
        
        Zipcode__c zipcode = zipcodes[0];
        
        // Find dealer mapping for this zipcode
        List<Zipcode_Dealer_Mapping__c> mappings = [
            SELECT Id, Account__c, Account__r.Name, Account__r.BillingStreet,
                   Account__r.BillingCity, Account__r.BillingState, 
                   Account__r.BillingPostalCode, Account__r.Phone
            FROM Zipcode_Dealer_Mapping__c
            WHERE Zipcode__c = :zipcode.Id
            AND Account__c != null
            WITH USER_MODE
            ORDER BY CreatedDate ASC
            LIMIT 1
        ];
        
        if (mappings.isEmpty()) {
            throw new DealerLocationException('No dealer found for zipcode: ' + normalizedZipcode);
        }
        
        Zipcode_Dealer_Mapping__c mapping = mappings[0];
        
        // Build dealer result
        DealerResult result = new DealerResult();
        result.dealerId = mapping.Account__c;
        result.dealerName = mapping.Account__r.Name;
        result.address = mapping.Account__r.BillingStreet;
        result.city = mapping.Account__r.BillingCity ?? zipcode.City__c;
        result.state = mapping.Account__r.BillingState ?? zipcode.State__c;
        result.zipcode = mapping.Account__r.BillingPostalCode ?? normalizedZipcode;
        result.phone = mapping.Account__r.Phone;
        
        return result;
    }
    
    /**
     * @description Gets detailed dealer information by dealer Id
     * @param dealerId The Id of the dealer Account
     * @return DealerResult containing complete dealer information
     * @throws DealerLocationException if dealer not found
     * @example
     * DealerResult dealer = DealerLocationService.getDealerDetails(dealerId);
     */
    public static DealerResult getDealerDetails(Id dealerId) {
        if (dealerId == null) {
            throw new DealerLocationException('Dealer Id cannot be null');
        }
        
        List<Account> dealers = [
            SELECT Id, Name, BillingStreet, BillingCity, BillingState,
                   BillingPostalCode, Phone
            FROM Account
            WHERE Id = :dealerId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (dealers.isEmpty()) {
            throw new DealerLocationException('Dealer not found');
        }
        
        Account dealer = dealers[0];
        
        DealerResult result = new DealerResult();
        result.dealerId = dealer.Id;
        result.dealerName = dealer.Name;
        result.address = dealer.BillingStreet;
        result.city = dealer.BillingCity;
        result.state = dealer.BillingState;
        result.zipcode = dealer.BillingPostalCode;
        result.phone = dealer.Phone;
        
        return result;
    }
    
    /**
     * @description Finds all dealers for a given zipcode
     * @param zipcodeValue The zipcode to search for
     * @return List of DealerResult containing all dealers in that area
     * @example
     * List<DealerResult> dealers = DealerLocationService.findAllDealersByZipcode('411014');
     */
    public static List<DealerResult> findAllDealersByZipcode(String zipcodeValue) {
        if (String.isBlank(zipcodeValue)) {
            return new List<DealerResult>();
        }
        
        String normalizedZipcode = zipcodeValue.trim();
        
        List<Zipcode__c> zipcodes = [
            SELECT Id, Name, City__c, State__c
            FROM Zipcode__c
            WHERE Name = :normalizedZipcode
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (zipcodes.isEmpty()) {
            return new List<DealerResult>();
        }
        
        List<Zipcode_Dealer_Mapping__c> mappings = [
            SELECT Id, Account__c, Account__r.Name, Account__r.BillingStreet,
                   Account__r.BillingCity, Account__r.BillingState, 
                   Account__r.BillingPostalCode, Account__r.Phone
            FROM Zipcode_Dealer_Mapping__c
            WHERE Zipcode__c = :zipcodes[0].Id
            AND Account__c != null
            WITH USER_MODE
            ORDER BY Account__r.Name ASC
        ];
        
        List<DealerResult> results = new List<DealerResult>();
        
        for (Zipcode_Dealer_Mapping__c mapping : mappings) {
            DealerResult result = new DealerResult();
            result.dealerId = mapping.Account__c;
            result.dealerName = mapping.Account__r.Name;
            result.address = mapping.Account__r.BillingStreet;
            result.city = mapping.Account__r.BillingCity ?? zipcodes[0].City__c;
            result.state = mapping.Account__r.BillingState ?? zipcodes[0].State__c;
            result.zipcode = mapping.Account__r.BillingPostalCode ?? normalizedZipcode;
            result.phone = mapping.Account__r.Phone;
            results.add(result);
        }
        
        return results;
    }
}