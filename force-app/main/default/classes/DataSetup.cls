public class DataSetup {

    //create account, assets and zipcode records
    public static void createRecords(){
        Datetime runTs = System.now();
        String runTag = runTs.formatGmt('yyyyMMdd_HHmmss\'Z\'');
        
        List<Account> dealers = new List<Account>();
        List<String> dealerNames = new List<String>{
            'TestDrive Motors - Pune',
            'City Wheels - Mumbai',
            'Highway Auto - Pune',
            'Metro Drive - Mumbai',
            'Prime Autohaus - Pune',
            'Harbor Motors - Mumbai',
            'Sunrise Dealers - Pune'
        };
        for (String baseName : dealerNames) {
            Account a = new Account(
                Name = baseName,
                Type = 'Dealer',
                Industry = 'Automotive',
                RecordTypeId = '012ak00000Aej0jAAB',
                BillingStreet = '123 Auto Lane',
                BillingCity = baseName.contains('Mumbai') ? 'Mumbai' : 'Pune',
                BillingState = 'Maharashtra',
                BillingPostalCode = baseName.contains('Mumbai') ? '400008' : '411001',
                BillingCountry = 'India',
                Phone = '+91 202-555-' + String.valueOf(Math.mod(Crypto.getRandomInteger(), 9000) + 1000)
            );
            dealers.add(a);
        }
        insert dealers;
        
        // Create Contact with typical required fields
        Contact con = new Contact(
            LastName = 'Doe',                 // Standard required on Contact
            AccountId = dealers[0].Id,               // Required unless Person Accounts enabled and you create a Person Contact
            FirstName = 'John',
            Salutation = 'Mr.',               // Ensure this value exists in your org's Salutation picklist
            Email = 'john.doe@example.com',
            Phone = '9876543210',
            MobilePhone = '9876500000',
            MailingStreet = '221B Baker Street',
            MailingCity = 'Pune',
            MailingState = 'MH',
            MailingPostalCode = '411001',
            MailingCountry = 'India',
            Title = 'Test Contact',
            Department = 'Testing'
        );
        insert con;
        
        // Create Zipcodes (custom object)
        List<Zipcode__c> zips = new List<Zipcode__c>();
        
        List<String> puneZips = new List<String>{ '411001', '411002', '411003', '411004', '411005' };
        List<String> mumbaiZips = new List<String>{ '400006', '400007', '400008', '400009', '400010' };
        
        for (String z : puneZips) {
            zips.add(new Zipcode__c(
                Name = z + '-' + 'Pune',
                City__c = 'Pune',
                State__c = 'Maharashtra',
                Country__c = 'India'
            ));
        }
        for (String z : mumbaiZips) {
            zips.add(new Zipcode__c(
                Name = z + '-' + 'Mumbai',
                City__c = 'Mumbai',
                State__c = 'Maharashtra',
                Country__c = 'India'
            ));
        }
        insert zips;
        
        /*List<CarDef> cars = new List<CarDef>{
            new CarDef('Maruti Swift', 'ZXi', 'Red', 'Registered'),
            new CarDef('Hyundai i20', 'Asta', 'White', 'Registered'),
            new CarDef('Tata Nexon', 'XZ+', 'Blue', 'Registered'),
            new CarDef('Kia Seltos', 'GTX', 'Black', 'Registered'),
            new CarDef('Honda City', 'ZX', 'Silver', 'Registered'),
            new CarDef('Skoda Slavia', 'Style', 'Grey', 'Registered'),
            new CarDef('Volkswagen Virtus', 'GT', 'Carbon Steel', 'Registered'),
            new CarDef('Mahindra XUV700', 'AX7', 'Midnight Blue', 'Registered'),
            new CarDef('Toyota Hyryder', 'V Hybrid', 'Greenish Black', 'Registered'),
            new CarDef('MG Astor', 'Sharp', 'Orange', 'Registered'),
            new CarDef('Hyundai Creta', 'SX(O)', 'White Dual Tone', 'Registered'),
            new CarDef('Tata Punch', 'Creative', 'Atomic Orange', 'Registered'),
            new CarDef('Renault Kiger', 'RXZ', 'Caspian Blue', 'Registered'),
            new CarDef('Nissan Magnite', 'XV', 'Onyx Black', 'Registered'),
            new CarDef('Maruti Baleno', 'Alpha', 'Nexa Blue', 'Registered'),
            new CarDef('Honda Amaze', 'VX', 'Lunar Silver', 'Registered'),
            new CarDef('Kia Sonet', 'GTX+', 'Intense Red', 'Registered'),
            new CarDef('Toyota Glanza', 'V', 'Cafe White', 'Registered'),
            new CarDef('Mahindra Thar', 'LX', 'Rocky Beige', 'Registered'),
            new CarDef('Skoda Kushaq', 'Style', 'Honey Orange', 'Registered')
        };
      
        // Create Assets
        List<Asset> assets = new List<Asset>();
        Date today = Date.today();
        for (Integer i = 0; i < cars.size(); i++) {
            CarDef c = cars[i];
            String serial = 'VIN-' + String.valueOf(Math.abs(Crypto.getRandomInteger())) + '-' + i + '-' + runTag;
        
            Asset a = new Asset(
                Name = c.model + ' ' + c.trim + ' - ' + c.color ,
                AccountId = dealers[0].Id,
                ContactId = con.Id,
                Status = c.status,
                SerialNumber = serial,
                PurchaseDate = today.addDays(-365 - i),   // purchased over last ~year
                InstallDate = today.addDays(-300 - i),    // installed after purchase
                IsCompetitorProduct = false
            );
            assets.add(a);
        }
        insert assets;*/
        
        System.debug('Created Dealers: ' + dealers.size() + ', Zipcodes: ' + zips.size());
        System.debug('Run tag: ' + runTag);
    }
    
    // Car catalog for Assets
    class CarDef {
        String model;
        String trim;
        String color;
        String status;
        CarDef(String model, String trim, String color, String status) {
            this.model = model; this.trim = trim; this.color = color; this.status = status;
        }
    }
    
    //create Asset Dealer Mapping records
    /*public static void createAssetDealerMapping(){
        // Configurable constants
        Integer MIN_DEALERS_PER_ASSET = 1;
        Integer MAX_DEALERS_PER_ASSET = 5;
        Integer MAX_ASSETS_TO_PROCESS = 50; // safety cap for one run
                
        // 1) Load Dealers
        List<Account> dealers = [
            SELECT Id, Name
            FROM Account
            WHERE Type = 'Dealer'
            LIMIT 20
        ];
        if (dealers.isEmpty()) {
            System.debug(LoggingLevel.ERROR, 'No dealer Accounts found. Adjust dealerWhere filter or seed dealer data.');
            return;
        }
        
        // 2) Load Assets
        List<Asset> assets = [
            SELECT Id, Name
            FROM Asset
            WHERE Id != null
            LIMIT :MAX_ASSETS_TO_PROCESS
        ];
        if (assets.isEmpty()) {
            System.debug(LoggingLevel.ERROR, 'No Asset records found. Seed Assets first.');
            return;
        }
        
        // 3) For each Asset, ensure 1..5 mappings exist
        Set<Id> assetIds = new Set<Id>();
        for (Asset a : assets) assetIds.add(a.Id);
        
        // Adjust SObject/API name/fields if your junction differs
        Map<Id, List<Asset_Dealer_Mapping__c>> existingByAsset = new Map<Id, List<Asset_Dealer_Mapping__c>>();
        for (AggregateResult ar : [
            SELECT Asset__c a, COUNT(Id) c
            FROM Asset_Dealer_Mapping__c
            WHERE Asset__c IN :assetIds
            GROUP BY Asset__c
        ]) {
            existingByAsset.put((Id)ar.get('a'), new List<Asset_Dealer_Mapping__c>());
        }
        // Pull full existing mappings to keep us from creating duplicates with same dealer
        List<Asset_Dealer_Mapping__c> existingMappings = [
            SELECT Id, Asset__c, Account__c
            FROM Asset_Dealer_Mapping__c
            WHERE Asset__c IN :assetIds
            LIMIT 50000
        ];
        Map<Id, Set<Id>> existingDealerByAsset = new Map<Id, Set<Id>>();
        for (Asset_Dealer_Mapping__c adm : existingMappings) {
            if (!existingDealerByAsset.containsKey(adm.Asset__c)) {
                existingDealerByAsset.put(adm.Asset__c, new Set<Id>());
            }
            existingDealerByAsset.get(adm.Asset__c).add(adm.Account__c);
        }
        
        // 4) Build new mappings needed per asset to reach between MIN and MAX randomly
        // If an asset already has >= MIN, we leave it as-is. If it has 0, we add between 1..5.
        List<Asset_Dealer_Mapping__c> toInsert = new List<Asset_Dealer_Mapping__c>();
        Integer dealerCount = dealers.size();
        if (dealerCount == 0) {
            System.debug(LoggingLevel.ERROR, 'No dealers available for mapping.');
            return;
        }
        
        // Helper to pick a random subset without duplicates
        Set<Integer> usedIdx = new Set<Integer>();
        for (Asset a : assets) {
            Set<Id> already = existingDealerByAsset.containsKey(a.Id) ? existingDealerByAsset.get(a.Id) : new Set<Id>();
            Integer current = already.size();
        
            if (current >= MIN_DEALERS_PER_ASSET) {
                continue; // already satisfies minimum
            }
            // Decide how many new dealers to add: between MIN and MAX, but not exceeding available dealers
            Integer desiredTotal = Math.min(MAX_DEALERS_PER_ASSET, Math.max(MIN_DEALERS_PER_ASSET, 1 + (Integer)Math.floor(Math.random() * (MAX_DEALERS_PER_ASSET))));
            Integer need = Math.max(0, desiredTotal - current);
            if (need == 0) continue;
        
            // Pick random dealer indices, skipping those already mapped
            Integer safety = 0;
            usedIdx.clear();
            while (need > 0 && safety < 500) {
                safety++;
                Integer idx = (Integer)Math.floor(Math.random() * dealerCount);
                if (usedIdx.contains(idx)) continue;
                usedIdx.add(idx);
                Account pick = dealers[idx];
                if (already.contains(pick.Id)) continue;
        
                // Create junction
                Asset_Dealer_Mapping__c j = new Asset_Dealer_Mapping__c();
                j.Asset__c = a.Id;
                j.Account__c = pick.Id;
                toInsert.add(j);
        
                // Track so we don’t pick the same dealer twice for this asset
                already.add(pick.Id);
                need--;
                if (already.size() >= MAX_DEALERS_PER_ASSET) break;
                if (already.size() >= dealerCount) break; // no more unique dealers
            }
        }
        
        // 5) Insert new mappings in bulk
        if (!toInsert.isEmpty()) {
            Database.SaveResult[] sr = Database.insert(toInsert, false);
            Integer ok = 0, nok = 0;
            for (Database.SaveResult r : sr) {
                if (r.isSuccess()) ok++; else nok++;
            }
            System.debug(LoggingLevel.INFO, 'Inserted Asset_Dealer_Mapping__c: success=' + ok + ', failed=' + nok);
            if (nok > 0) {
                for (Database.SaveResult r : sr) {
                    if (!r.isSuccess()) {
                        for (Database.Error e : r.getErrors()) {
                            System.debug(LoggingLevel.ERROR, 'Error: ' + e.getMessage());
                        }
                    }
                }
            }
        } else {
            System.debug(LoggingLevel.INFO, 'No new mappings needed. All assets already meet minimum dealer mappings.');
        }
    }*/
    
    //create Zipcode Dealer Mapping records
    public static void createZipcodeDealerMapping(){
        // 1) Get dealers (Accounts) by name containing pune / mumbai
        List<Account> puneDealers = [
            SELECT Id, Name
            FROM Account
            WHERE Name LIKE '%pune%' OR Name LIKE '%Pune%' OR Name LIKE '%PUNE%'
        ];
        
        List<Account> mumbaiDealers = [
            SELECT Id, Name
            FROM Account
            WHERE Name LIKE '%mumbai%' OR Name LIKE '%Mumbai%' OR Name LIKE '%MUMBAI%'
        ];
        
        Map<String, Id> puneZips = new Map<String, Id>();
        Map<String, Id> mumbaiZips = new Map<String, Id>();
        
        List<Zipcode__c> zipcodeList = [SELECT Id, Name, City__c FROM Zipcode__c LIMIT 50];
        for(Zipcode__c zip : zipcodeList){
            if(zip.City__c == 'Pune'){
                puneZips.put(zip.Name, zip.Id);
            }
            if(zip.City__c == 'Mumbai'){
                mumbaiZips.put(zip.Name, zip.Id);
            }
        }
        
        // Create missing junctions
        List<Zipcode_Dealer_Mapping__c> toInsert = new List<Zipcode_Dealer_Mapping__c>();
        
        for (Account a : puneDealers) {
            for (Id zipId : puneZips.values()) {
                String k = a.Id + ':' + zipId;
                toInsert.add(new Zipcode_Dealer_Mapping__c(
                    Account__c = a.Id,
                    Zipcode__c = zipId
                ));
            }
        }
        
        for (Account a : mumbaiDealers) {
            for (Id zipId : mumbaiZips.values()) {
                String k = a.Id + ':' + zipId;
                toInsert.add(new Zipcode_Dealer_Mapping__c(
                    Account__c = a.Id,
                    Zipcode__c = zipId
                ));
            }
        }
        
        if (!toInsert.isEmpty()) {
            insert toInsert;
        }
        System.debug(LoggingLevel.INFO, 'Pune dealers found: ' + puneDealers.size());
        System.debug(LoggingLevel.INFO, 'Mumbai dealers found: ' + mumbaiDealers.size());
        System.debug(LoggingLevel.INFO, 'Zipcodes ensured Pune: ' + puneZips);
        System.debug(LoggingLevel.INFO, 'Zipcodes ensured Mumbai: ' + mumbaiZips);
        System.debug(LoggingLevel.INFO, 'New mappings inserted: ' + toInsert.size());
    }
    
    public static void createVehicleData() {

        // 1. Fetch dealer accounts
        List<Account> dealers = [
            SELECT Id, Name
            FROM Account
            LIMIT 7
        ];

        if (dealers.isEmpty()) {
            System.debug('No dealer accounts found');
            return;
        }

        // 2. Create Product2 records (required for VehicleDefinition)
        List<String> models = new List<String>{
            'Hyundai Creta 2024',
            'Tata Nexon EV 2024',
            'Mahindra Thar LX',
            'Honda City ZX',
            'Toyota Fortuner',
            'Kia Seltos GTX+',
            'Maruti Brezza',
            'MG Hector',
            'Skoda Kushaq',
            'Volkswagen Taigun'
        };

        List<Product2> productList = new List<Product2>();

        for (String model : models) {
            productList.add(new Product2(
                Name = model,
                IsActive = true
            ));
        }

        insert productList;

        // 3. Create Vehicle Definitions (now linked to ProductId)
        List<VehicleDefinition> vdList = new List<VehicleDefinition>();

        for (Integer i = 0; i < models.size(); i++) {
            vdList.add(new VehicleDefinition(
                Name = models[i],
                ProductId = productList[i].Id
            ));
        }

        insert vdList;

        // 4. Create Assets (demo vehicles)
        List<Asset> assetList = new List<Asset>();

        for (Integer i = 0; i < 10; i++) {

            Account dealer = dealers[Math.mod(i, dealers.size())];

            String dealerName = dealer.Name != null ? dealer.Name.toLowerCase() : '';

            String rtoCode;

            if (dealerName.contains('pune')) {
                rtoCode = 'MH12';
            } else if (dealerName.contains('mumbai')) {
                rtoCode = 'MH01';
            } else {
                rtoCode = 'MH00';
            }

            String regNumber = rtoCode + 'TD' + (1000 + i);
            String vin = 'VININD' + (10000 + i);

            assetList.add(new Asset(
                Name = models[i] + ' - ' + regNumber,
                AccountId = dealer.Id,
                Status = 'Available',
                SerialNumber = vin
            ));
        }

        insert assetList;

        // 5. Create Vehicles
        List<Vehicle> vehicleList = new List<Vehicle>();

        for (Integer i = 0; i < 10; i++) {

            vehicleList.add(new Vehicle(
                Name = models[i] + ' Test Drive Unit',
                VehicleDefinitionId = vdList[i].Id,
                AssetId = assetList[i].Id,
                VehicleIdentificationNumber = 'VININD' + (10000 + i),
                Status = 'Available'
            ));
        }

        insert vehicleList;

        System.debug('Test Drive Data created with Product2 → VehicleDefinition → Vehicle → Asset flow');
    }

    
}