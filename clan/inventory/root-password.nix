{
  clan.inventory = {
    instances.root-password = {
      module = {
        name = "users";
      };
      roles.default = {
        tags = [ "all" ];
        settings = {
          user = "root";
        };
      };
    };
  };
}
