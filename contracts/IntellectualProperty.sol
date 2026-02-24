//SPDX-License-Identifier: No

pragma solidity ^0.8.26;

contract PropertyStorage{
    address public immutable owner;
    address public businessLogicContract;
    enum PropertyType{Patent, CopyRight, Trademark, TradeSecret}
    enum PropertyStatus{Pending, Verified, Rejected, Expired}
    struct Property{
        uint256 propertyId;
        address inventor;
        address currentOwner;
        string propertyName;
        PropertyType propertyType;
        bytes32 contentHash; //description of property
        uint256 registrationDate;
        uint256 expirationDate;
        PropertyStatus status;
    }
    struct VerificationRecord{
        bool isVerified;
        address verifiedBy;
        uint256 verificationDate;
    }
    struct OwnershipHistory{
        address previousOwner;
        address currentOwner;
        uint256 transferDate;
    }

    uint256 propertiesCounter;

    mapping(uint256=>Property) public properties;
    mapping(uint256=>OwnershipHistory[]) transferRecords;
    mapping(uint256=>VerificationRecord) verificationRecord;
    //store current owner
    mapping(uint256=>address) public propertyOwner;
    //all properties invented by specific user
    mapping(address=>uint256[]) public propertiesInvented;
    //properties owned(ownership) by specific user
    mapping(address=>uint256[]) public propertiesOwned;
    //to check the uniqueness of content
    mapping(bytes32=>bool) public isContentHash;
    //only registered user can create/own property
    mapping(address=>bool) public isUser;
    //admin to register users
    mapping(address=>bool) public isAdmin;
    //verifiers
    mapping(address=>bool) public isVerifier;

    constructor(){
        owner = msg.sender;
        isAdmin[msg.sender] = true;
    }

    //modifiers
    modifier onlyValidPropertyId(uint256 _propertyId){
        require(_propertyId > 0 && _propertyId <= propertiesCounter, "InvalidPropertyId");
        _;
    }

    modifier onlyBusinessLogic(){
        require(msg.sender == businessLogicContract, "NotBusinessLogic");
        _;
    }
    modifier onlyValidProperty(uint256 _propertyId){
        Property memory property = properties[_propertyId];
        require(block.timestamp < property.expirationDate, "AlreadyExpired");
        require(property.status == PropertyStatus.Verified, "NotVerified");
        _;
    }

    //set business logic's contract
    function setBusinessLogicContract(address _businessLogic) external{
        require(msg.sender == owner, "NotOwner");
        require(businessLogicContract == address(0), "AlreadySet");
        businessLogicContract = _businessLogic;
    }

    //events
    event PropertyAdded(uint256 propertyid);
    event OwnershipTransferred(uint256 indexed propertyId, address indexed previousOwner, address indexed newOwner);
    event PropertyVerified(uint256 propertyId, bool approved, address indexed verifier);
    event VerifierAdded(address indexed verifier);
    event UserRegistered(address indexed user);
    event AdminRegistered(address indexed admin);

    //getters

    function getProperty(uint256 _propertyId) onlyValidPropertyId(_propertyId) external view returns(Property memory){
        return properties[_propertyId];
    }
    function getTransferRecords(uint256 _propertyId) onlyValidPropertyId(_propertyId) external view returns(OwnershipHistory[] memory){
        return transferRecords[_propertyId];
    }

    function getPropertyCurrentOwner(uint256 _propertyId) onlyValidPropertyId(_propertyId) external view returns(address){
        return propertyOwner[_propertyId];
    }
    function getPropertyInventor(uint256 _propertyId) onlyValidPropertyId(_propertyId) external view returns(address){
        return properties[_propertyId].inventor;
    }
    function getRegistrationDate(uint256 _propertyId) onlyValidPropertyId(_propertyId) external view returns(uint256){
        return properties[_propertyId].registrationDate;
    }
    function getPropertyOwned(address _owner) external view returns(uint256[] memory){
        return propertiesOwned[_owner];
    }
    function getPropertiesInvented(address _owner) external view returns(uint256[] memory){
        return propertiesInvented[_owner];
    }
    function isUserRegistered(address _user) external view returns(bool){
        return isUser[_user];
    }
    function isCallerAdmin(address _admin) external view returns(bool){
        return isAdmin[_admin];
    }
    function isUserVerifier(address _verifier) external view returns(bool){
        return isVerifier[_verifier];
    }
    function getVerificationDetails(uint256 _propertyId) onlyValidPropertyId(_propertyId) external view returns(VerificationRecord memory){
        return verificationRecord[_propertyId];
    }

    //setters

    function addProperty(
        address _inventor,
        address _currentOwner,
        string memory _propertyName,
        PropertyType _propertyType,
        bytes32 _contentHash,
        uint256 _registrationDate,
        uint256 _expirationDate) external onlyBusinessLogic(){
            require(!isContentHash[_contentHash], "AlreadyInvented");
            propertiesCounter++;
            Property memory property = Property({
            propertyId: propertiesCounter,
            inventor: _inventor,
            currentOwner: _currentOwner,
            propertyName: _propertyName,
            propertyType: _propertyType,
            contentHash: _contentHash,
            registrationDate: _registrationDate,
            expirationDate: _expirationDate,
            status: PropertyStatus.Pending
        });
        properties[propertiesCounter] = property;
        propertyOwner[propertiesCounter] = _currentOwner;
        propertiesInvented[_inventor].push(propertiesCounter);
        propertiesOwned[_inventor].push(propertiesCounter);
        isContentHash[_contentHash] = true;
        emit PropertyAdded(propertiesCounter);
    }

    function transferPropertyOwnership(uint256 _propertyId, address _to) external onlyValidPropertyId(_propertyId) onlyValidProperty(_propertyId) onlyBusinessLogic(){
        require(isUser[_to], "ReceiverNotRegistered");
        Property storage property = properties[_propertyId];
        address previousOwner = property.currentOwner;
        property.currentOwner = _to;

        transferRecords[_propertyId].push(OwnershipHistory({
            previousOwner: previousOwner,
            currentOwner: _to,
            transferDate: block.timestamp
        }));
        //new owner
        propertyOwner[_propertyId] = _to;
        //remove property from old owner's propertiesOwned
        uint256[] storage userProperties = propertiesOwned[previousOwner];
        for(uint256 i = 0; i < userProperties.length; i ++){
            if(userProperties[i] == _propertyId){
                userProperties[i] = userProperties[userProperties.length - 1];
                userProperties.pop();
                break;
            }
        }
        //add property to new owner's propertiesOwned
        propertiesOwned[_to].push(_propertyId);
        emit OwnershipTransferred(_propertyId, previousOwner, _to);
    }
    function propertyVerification(uint256 _propertyId, bool _approved, address _verifier) onlyBusinessLogic() onlyValidPropertyId(_propertyId) external{
        Property storage property = properties[_propertyId];
        require(property.status == PropertyStatus.Pending, "NotInPending");
        if(_approved){
            verificationRecord[_propertyId] = VerificationRecord({
                isVerified: true,
                verifiedBy: _verifier,
                verificationDate: block.timestamp
            });
            property.status = PropertyStatus.Verified;
        } else{
            verificationRecord[_propertyId] = VerificationRecord({
                isVerified: false,
                verifiedBy: _verifier,
                verificationDate: block.timestamp
            });
            property.status = PropertyStatus.Rejected;
        }
        emit PropertyVerified(_propertyId, _approved, _verifier);
    }
    function registerUser(address _user) external onlyBusinessLogic(){
        require(!isUser[_user], "AlreadyRegistered");
        isUser[_user] = true;
        emit UserRegistered(_user);
    }
    function setAdmin(address _newAdmin) external onlyBusinessLogic(){
        require(!isAdmin[_newAdmin], "AlreadyAdmin");
        isAdmin[_newAdmin] = true;
        emit AdminRegistered(_newAdmin);
    }

    function setVerifier(address _verifier) external onlyBusinessLogic(){
        require(!isVerifier[_verifier], "AlreadyVerifier");
        isVerifier[_verifier] = true;
        emit VerifierAdded(_verifier);
    }

}

contract IntellectualProperty{
    PropertyStorage public propertyStorage;

    constructor(address _propertyStorage){
        propertyStorage = PropertyStorage(_propertyStorage);

    }

    modifier onlyOwner(uint256 _propertyId){
        require(msg.sender == propertyStorage.getPropertyCurrentOwner(_propertyId), "NotOwner");
        _;
    }

    //setters
    function createIP(string memory _propertyName, PropertyStorage.PropertyType _propertyType, bytes32 _contentHash, uint256 _registrationDate, uint256 _expirationDate) public{
        require(msg.sender != address(0), "InvalidAddress");
        require(propertyStorage.isUserRegistered(msg.sender), "NotRegistered");
        require(_registrationDate < _expirationDate, "InvalidDates");

        propertyStorage.addProperty(msg.sender, msg.sender, _propertyName, _propertyType, _contentHash, _registrationDate, _expirationDate);
    }

    function transferOwnership(uint256 _propertyId, address _to) public onlyOwner(_propertyId){
        require(_to != address(0), "InvalidReceiver");
        propertyStorage.transferPropertyOwnership(_propertyId, _to);
    }

    function userRegistration(address _user) external{
        require(_user != address(0), "InvalidAddress");
        require(propertyStorage.isCallerAdmin(msg.sender), "NotAllowed");
        propertyStorage.registerUser(_user);
    }
    function addAdmin(address _newAdmin) external{
        require(propertyStorage.isCallerAdmin(msg.sender), "NotAllowed");
        require(_newAdmin != address(0), "InvalidAddress");
        propertyStorage.setAdmin(_newAdmin);
    }
    function addVerifier(address _newVerifier) external{
        require(propertyStorage.isCallerAdmin(msg.sender), "NotAllowed");
        require(_newVerifier != address(0), "InvalidAddress");
        propertyStorage.setVerifier(_newVerifier);
    }

    function propertyVerification(uint256 _propertyId, bool _approved) external{
        require(propertyStorage.isUserVerifier(msg.sender), "NotVerifier");
        propertyStorage.propertyVerification(_propertyId, _approved, msg.sender);
    }

    //getters

    function getProperty(uint256 _propertyId) public view returns(PropertyStorage.Property memory){
        return propertyStorage.getProperty(_propertyId);
    }
    function getPropertyInventor(uint256 _propertyId) public view returns(address){
        return propertyStorage.getPropertyInventor(_propertyId);
    }
    function getPropertyowner(uint256 _propertyId) public view returns(address){
        return propertyStorage.getPropertyCurrentOwner(_propertyId);
    }
    function getPropertyTransferRecords(uint256 _propertyId) public view returns(PropertyStorage.OwnershipHistory[] memory){
        return propertyStorage.getTransferRecords(_propertyId);
    }
    function getPropertiesOwned(address _owner) public view returns(uint256[] memory){
        return propertyStorage.getPropertyOwned(_owner);
    }
    function getPropertiesInvented(address _inventor) public view returns(uint256[] memory){
        return propertyStorage.getPropertiesInvented(_inventor);
    }

    function getHash(string memory _text) public pure returns(bytes32){
        return keccak256(abi.encodePacked(_text));
    }
    function isUserRegistered(address _user) public view returns(bool){
        return propertyStorage.isUserRegistered(_user);
    }
    function isAdmin(address _admin) public view returns(bool){
        return propertyStorage.isCallerAdmin(_admin);
    }
    function isVerifier(address _verifier) public view returns(bool){
        return propertyStorage.isUserVerifier(_verifier);
    }
    function getVerificationDetails(uint256 _propertyId) external view returns(PropertyStorage.VerificationRecord memory){
        return propertyStorage.getVerificationDetails(_propertyId);
    }
}