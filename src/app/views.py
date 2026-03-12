from django.shortcuts import render
from django.http import JsonResponse
from .models import Item

def index(request):
    items = list(Item.objects.values('id', 'name', 'created'))
    return JsonResponse({'items': items})
