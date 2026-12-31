# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Rails::RFC6570::Helper do
  subject(:helper) do
    routes = self.routes

    Class.new do
      def url_options
        {host: 'www.example.org'}
      end

      include routes.url_helpers
      include Rails::RFC6570::Helper
    end.new
  end

  let(:routes) do
    ActionDispatch::Routing::RouteSet.new.tap do |routes|
      routes.draw do
        get '/path/:id', to: 'controller#action', as: :test1
      end
    end
  end

  describe '#rfc6570_routes' do
    it 'returns dictionary of all named routes' do
      expect(helper.rfc6570_routes).to eq({
        test1: Addressable::Template.new('http://www.example.org/path/{id}'),
      })
    end
  end

  describe '#rfc6570_route' do
    it 'returns template for named route' do
      expect(helper.rfc6570_route(:test1)).to eq Addressable::Template.new('http://www.example.org/path/{id}')
    end

    context 'when routes share an action with query parameters' do
      let(:routes) do
        ActionDispatch::Routing::RouteSet.new.tap do |routes|
          routes.draw do
            get '/users/:user_id/permissions', to: 'permissions#index', as: :user_permissions
            get '/permissions', to: 'permissions#index', as: :permissions
          end
        end
      end

      let(:controller) { stub_const('PermissionsController', Class.new(ApplicationController)) }
      let(:nested) { helper.rfc6570_route(:user_permissions, path_only: true) }

      it 'omits the query parameter only on the route that uses it in the path' do
        controller.rfc6570_params index: %i[context user_id]

        expect(nested.pattern).to eq '/users/{user_id}/permissions{?context}'
        expect(helper.rfc6570_route(:permissions, path_only: true).pattern).to eq '/permissions{?context,user_id}'
      end

      it 'omits the query expression when all parameters are present in the path' do
        controller.rfc6570_params index: %w[user_id]

        expect(nested.pattern).to eq '/users/{user_id}/permissions'
      end
    end

    it 'raise KeyError with unknown named route' do
      expect { helper.rfc6570_route(:not_found) }.to raise_error KeyError
    end
  end
end
