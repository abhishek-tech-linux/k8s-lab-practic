provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "rg" {
  name     = "k8s-hardway"
  location = "centralindia"
}


# Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = "k8s-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}


# Subnet
resource "azurerm_subnet" "subnet" {
  name                 = "k8s-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}


# Public IPs for each VM
resource "azurerm_public_ip" "pip" {
  count               = 3
  name                = "k8s-pip-${count.index}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Dynamic"
  sku                 = "Basic"
}

# NICs for each VM
resource "azurerm_network_interface" "nic" {
  count               = 3
  name                = "k8s-nic-${count.index}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip[count.index].id
  }
}

# Cloud-init script for master node
#data "template_file" "master_cloudinit" {
#  template = file("${path.module}/cloudinit-master.yaml")
#}

# Cloud-init script for worker nodes
#data "template_file" "worker_cloudinit" {
#  template = file("${path.module}/cloudinit-worker.yaml")
#}

# Multiple Linux VMs
resource "azurerm_linux_virtual_machine" "vm" {
  count               = 3
  name                = "k8s-node-${count.index}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = "Standard_B2s"
  admin_username      = "azureuser"
  admin_password      = var.admin_password
  disable_password_authentication = false

  network_interface_ids = [azurerm_network_interface.nic[count.index].id]


  os_disk {
    name                 = "k8s-osdisk-${count.index}"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
  #custom_data = base64encode(
  #  count.index == 0 ? data.template_file.master_cloudinit.rendered : data.template_file.worker_cloudinit.rendered
  #)
}