/**
 * @description Service class for vehicle inventory and availability operations.
 *              Manages vehicle lookups and model information.
 * @author Salesforce
 * @date 2026
 */
public with sharing class VehicleInventoryService {
    
    /**
     * @description Custom exception for vehicle inventory operations
     */
    public class VehicleInventoryException extends Exception {}
    
    /**
     * @description Wrapper class for vehicle information
     */
    public class VehicleInfo {
        public Id vehicleId { get; set; }
        public String vehicleName { get; set; }
        public String model { get; set; }
        public String vin { get; set; }
        public String status { get; set; }
        public Id dealerId { get; set; }
    }
    
    /**
     * @description Gets available vehicles at a specific dealer location
     * @param dealerId The Id of the dealer Account
     * @param modelFilter Optional filter for specific model (partial match)
     * @return List of VehicleInfo for available vehicles
     * @example
     * List<VehicleInfo> vehicles = VehicleInventoryService.getAvailableVehicles(dealerId, 'Tesla');
     * for (VehicleInfo v : vehicles) {
     *     System.debug('Available: ' + v.model);
     * }
     */
    public static List<VehicleInfo> getAvailableVehicles(Id dealerId, String modelFilter) {
        if (dealerId == null) {
            throw new VehicleInventoryException('Dealer Id cannot be null');
        }
        
        String queryString = 
            'SELECT Id, Name, Status, ModelName, CurrentOwnerId, ' +
            'VehicleIdentificationNumber ' +
            'FROM Vehicle ' +
            'WHERE CurrentOwnerId = :dealerId ' +
            'WITH USER_MODE ' +
            'ORDER BY Name ASC ' +
            'LIMIT 100';
        
        List<Vehicle> vehicles = Database.query(queryString);
        
        List<VehicleInfo> results = new List<VehicleInfo>();
        
        for (Vehicle v : vehicles) {
            // Apply model filter if provided
            if (String.isNotBlank(modelFilter)) {
                String vehicleType = v.ModelName ?? '';
                if (!vehicleType.containsIgnoreCase(modelFilter)) {
                    continue;
                }
            }
            
            VehicleInfo info = new VehicleInfo();
            info.vehicleId = v.Id;
            info.vehicleName = v.Name;
            info.model = v.ModelName;
            info.vin = v.VehicleIdentificationNumber;
            info.status = v.Status;
            info.dealerId = v.CurrentOwnerId;
            results.add(info);
        }
        
        return results;
    }
    
    /**
     * @description Gets all unique vehicle models available across all dealers
     * @return List of unique vehicle model names
     * @example
     * List<String> models = VehicleInventoryService.getAllVehicleModels();
     */
    public static List<String> getAllVehicleModels() {
        Set<String> modelSet = new Set<String>();
        
        // Query Vehicle records for all unique models
        List<AggregateResult> vehicleTypes = [
            SELECT ModelName
            FROM Vehicle
            WHERE ModelName != null
            WITH USER_MODE
            GROUP BY ModelName
            LIMIT 100
        ];
        
        for (AggregateResult ar : vehicleTypes) {
            String vType = (String) ar.get('ModelName');
            if (String.isNotBlank(vType)) {
                modelSet.add(vType);
            }
        }
        
        List<String> models = new List<String>(modelSet);
        models.sort();
        return models;
    }
    
    /**
     * @description Finds a specific vehicle by model at a dealer
     * @param dealerId The dealer Account Id
     * @param modelName The vehicle model to find
     * @return VehicleInfo for the matched vehicle, or null if not found
     * @example
     * VehicleInfo vehicle = VehicleInventoryService.findVehicleByModel(dealerId, 'Tesla Model 3');
     */
    public static VehicleInfo findVehicleByModel(Id dealerId, String modelName) {
        if (dealerId == null || String.isBlank(modelName)) {
            return null;
        }
        
        List<Vehicle> vehicles = [
            SELECT Id, Name, Status, ModelName, CurrentOwnerId,
                   VehicleIdentificationNumber
            FROM Vehicle
            WHERE CurrentOwnerId = :dealerId
            AND ModelName LIKE :('%' + modelName + '%')
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (vehicles.isEmpty()) {
            return null;
        }
        
        Vehicle v = vehicles[0];
        VehicleInfo info = new VehicleInfo();
        info.vehicleId = v.Id;
        info.vehicleName = v.Name;
        info.model = v.ModelName;
        info.vin = v.VehicleIdentificationNumber;
        info.status = v.Status;
        info.dealerId = v.CurrentOwnerId;
        
        return info;
    }
    
    /**
     * @description Gets vehicle details by Id
     * @param vehicleId The Id of the vehicle
     * @return VehicleInfo with complete vehicle details
     * @throws VehicleInventoryException if vehicle not found
     * @example
     * VehicleInfo vehicle = VehicleInventoryService.getVehicleDetails(vehicleId);
     */
    public static VehicleInfo getVehicleDetails(Id vehicleId) {
        if (vehicleId == null) {
            throw new VehicleInventoryException('Vehicle Id cannot be null');
        }
        
        List<Vehicle> vehicles = [
            SELECT Id, Name, Status, ModelName, CurrentOwnerId,
                   VehicleIdentificationNumber
            FROM Vehicle
            WHERE Id = :vehicleId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (vehicles.isEmpty()) {
            throw new VehicleInventoryException('Vehicle not found');
        }
        
        Vehicle v = vehicles[0];
        VehicleInfo info = new VehicleInfo();
        info.vehicleId = v.Id;
        info.vehicleName = v.Name;
        info.model = v.ModelName;
        info.vin = v.VehicleIdentificationNumber;
        info.status = v.Status;
        info.dealerId = v.CurrentOwnerId;
        
        return info;
    }
}