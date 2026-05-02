/**
 * @description Test data factory for creating test records across all test classes.
 *              Centralizes test data creation to ensure consistency and maintainability.
 * @author Salesforce
 * @date 2026
 */
@isTest
public class TestDataFactory {
    
    // ─── Lead Creation ───────────────────────────────────────────────────────
    
    /**
     * @description Creates Lead records for testing
     * @param count Number of Leads to create
     * @param doInsert Whether to insert the records
     * @return List of Lead records
     */
    public static List<Lead> createLeads(Integer count, Boolean doInsert) {
        List<Lead> leads = new List<Lead>();
        
        for (Integer i = 0; i < count; i++) {
            Lead l = new Lead(
                FirstName = 'Test',
                LastName = 'Lead' + i,
                Company = 'Test Company ' + i,
                MobilePhone = '98765432' + String.valueOf(i).leftPad(2, '0'),
                PostalCode = '41101' + String.valueOf(Math.mod(i, 10)),
                Status = 'Open - Not Contacted',
                LeadSource = 'Test Drive Booking'
            );
            leads.add(l);
        }
        
        if (doInsert) {
            insert leads;
        }
        
        return leads;
    }
    
    // ─── Account Creation ────────────────────────────────────────────────────
    
    /**
     * @description Creates Business Account records for dealers
     * @param count Number of Accounts to create
     * @param doInsert Whether to insert the records
     * @return List of Account records
     */
    public static List<Account> createDealerAccounts(Integer count, Boolean doInsert) {
        List<Account> accounts = new List<Account>();
        
        for (Integer i = 0; i < count; i++) {
            Account acc = new Account(
                Name = 'Test Dealer ' + i,
                BillingStreet = i + ' Main Street',
                BillingCity = 'Pune',
                BillingState = 'Maharashtra',
                BillingPostalCode = '41101' + String.valueOf(Math.mod(i, 10)),
                Phone = '02012345' + String.valueOf(i).leftPad(3, '0')
            );
            accounts.add(acc);
        }
        
        if (doInsert) {
            insert accounts;
        }
        
        return accounts;
    }
    
    /**
     * @description Creates Person Account records for customers
     * @param count Number of Person Accounts to create
     * @param doInsert Whether to insert the records
     * @return List of Account records
     */
    public static List<Account> createPersonAccounts(Integer count, Boolean doInsert) {
        List<Account> accounts = new List<Account>();
        
        for (Integer i = 0; i < count; i++) {
            Account acc = new Account(
                FirstName = 'Test',
                LastName = 'Customer' + i,
                PersonMobilePhone = '98765432' + String.valueOf(i).leftPad(2, '0'),
                PersonMailingStreet = i + ' Customer Street',
                PersonMailingCity = 'Mumbai',
                PersonMailingState = 'Maharashtra',
                PersonMailingPostalCode = '40000' + String.valueOf(Math.mod(i, 10))
            );
            accounts.add(acc);
        }
        
        if (doInsert) {
            insert accounts;
        }
        
        return accounts;
    }
    
    // ─── Zipcode Creation ────────────────────────────────────────────────────
    
    /**
     * @description Creates Zipcode__c records
     * @param count Number of Zipcodes to create
     * @param doInsert Whether to insert the records
     * @return List of Zipcode__c records
     */
    public static List<Zipcode__c> createZipcodes(Integer count, Boolean doInsert) {
        List<Zipcode__c> zipcodes = new List<Zipcode__c>();
        
        for (Integer i = 0; i < count; i++) {
            Zipcode__c zc = new Zipcode__c(
                Name = '41101' + String.valueOf(Math.mod(i, 10)),
                City__c = 'Pune',
                State__c = 'Maharashtra',
                Country__c = 'India'
            );
            zipcodes.add(zc);
        }
        
        if (doInsert) {
            insert zipcodes;
        }
        
        return zipcodes;
    }
    
    // ─── Zipcode Dealer Mapping Creation ─────────────────────────────────────
    
    /**
     * @description Creates Zipcode_Dealer_Mapping__c records
     * @param zipcodes List of Zipcode__c records
     * @param dealers List of Account records (dealers)
     * @param doInsert Whether to insert the records
     * @return List of Zipcode_Dealer_Mapping__c records
     */
    public static List<Zipcode_Dealer_Mapping__c> createZipcodeDealerMappings(
        List<Zipcode__c> zipcodes, 
        List<Account> dealers, 
        Boolean doInsert
    ) {
        List<Zipcode_Dealer_Mapping__c> mappings = new List<Zipcode_Dealer_Mapping__c>();
        
        Integer mappingCount = Math.min(zipcodes.size(), dealers.size());
        
        for (Integer i = 0; i < mappingCount; i++) {
            Zipcode_Dealer_Mapping__c mapping = new Zipcode_Dealer_Mapping__c(
                Zipcode__c = zipcodes[i].Id,
                Account__c = dealers[i].Id
            );
            mappings.add(mapping);
        }
        
        if (doInsert) {
            insert mappings;
        }
        
        return mappings;
    }
    
    // ─── Vehicle Creation ────────────────────────────────────────────────────
    
    /**
     * @description Creates Vehicle records
     * @param dealerAccounts List of dealer Account records
     * @param vehiclesPerDealer Number of vehicles per dealer
     * @param doInsert Whether to insert the records
     * @return List of Vehicle records
     */
    public static List<Vehicle> createVehicles(
        List<Account> dealerAccounts, 
        Integer vehiclesPerDealer,
        Boolean doInsert
    ) {
        List<Vehicle> vehicles = new List<Vehicle>();
        List<String> models = new List<String>{'Tesla Model 3', 'Tesla Model S', 'BMW i4', 'Audi e-tron'};
        
        Integer counter = 0;
        for (Account dealer : dealerAccounts) {
            for (Integer i = 0; i < vehiclesPerDealer; i++) {
                String model = models[Math.mod(counter, models.size())];
                Vehicle v = new Vehicle(
                    Name = model + ' - ' + counter,
                    CurrentOwnerId = dealer.Id,
                    Status = 'Available',
                    VehicleIdentificationNumber = 'TEST' + String.valueOf(counter).leftPad(13, '0')
                );
                vehicles.add(v);
                counter++;
            }
        }
        
        if (doInsert) {
            insert vehicles;
        }
        
        return vehicles;
    }
    
    // ─── Test Drive Creation ─────────────────────────────────────────────────
    
    /**
     * @description Creates Test_Drive__c records
     * @param customers List of customer Account/Lead Ids
     * @param dealers List of dealer Account records
     * @param vehicles List of Vehicle records
     * @param doInsert Whether to insert the records
     * @return List of Test_Drive__c records
     */
    public static List<Test_Drive__c> createTestDrives(
        List<Id> customers,
        List<Account> dealers,
        List<Vehicle> vehicles,
        Boolean doInsert
    ) {
        List<Test_Drive__c> testDrives = new List<Test_Drive__c>();
        List<String> models = new List<String>{'Tesla Model 3', 'Tesla Model S', 'BMW i4', 'Audi e-tron'};
        
        Integer count = Math.min(customers.size(), Math.min(dealers.size(), vehicles.size()));
        
        for (Integer i = 0; i < count; i++) {
            Decimal mobileNumber = Decimal.valueOf('9876543200') + i;
            Test_Drive__c td = new Test_Drive__c(
                Customer__c = customers[i],
                Dealer__c = dealers[i].Id,
                Vehicle__c = vehicles[i].Id,
                Mobile_Number__c = mobileNumber,
                Model__c = models[Math.mod(i, models.size())],
                Test_Drive_Date_Time__c = DateTime.now().addDays(2 + i),
                Status__c = 'Scheduled',
                Zip_Code__c = dealers[i].BillingPostalCode
            );
            testDrives.add(td);
        }
        
        if (doInsert) {
            insert testDrives;
        }
        
        return testDrives;
    }
}